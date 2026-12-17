# Register of recipes

Written by `tools/content_report.gd` from the data of every mod; do not edit by hand, CI checks that the register is fresh.
The fields of a recipe: [DATA_MODEL.md](../DATA_MODEL.md), the rules: section 6 of
[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md), what comes of what along the chains: [content-graph.md](content-graph.md).

A recipe is learnt once everything it uses up has been in the bag and the skill of its work has reached its
level (decision 202; Opens at: the skill and level, — at once). Uses up: taken from the bag when the work
joins the queue (cancelling gives it back); in the bag: needed while the work goes on, not used up. Station:
where it is made; one that stands in for it (`serves`) does too. Tools: classes, one of each in the bag; wear:
how many blows each thing made takes off the tool when wear is on. By-product: what comes out with the thing
made, by a chance the number of the work decides, not luck. Depth: steps of making from the start to the thing
by this recipe; era: the latest era of what the recipe needs (the map of the eras is in
[content-graph.md](content-graph.md)). Alternatives: the other recipes of the same thing.

## Summary

| Process | Recipes | Made at |
|---|---|---|
| Crafting (`craft`) | 242 | hands, Campfire, Workbench, Anvil, Loom, Potter's wheel |
| Refining (`refine`) | 67 | hands, Workbench, Drying rack, Compost bin, Loom, Hand quern |
| Smelting and firing (`smelt`) | 20 | Forge, Bloomery, Kiln |
| Cooking (`cook`) | 78 | Campfire, Smokehouse, Kiln |

## Crafting (`craft`)

| Recipe | Makes | Uses up | In the bag | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|---|
| Bandage `plants:bandage` | Bandage ×1 | Moss ×2, Fiber ×2 | — | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Poultice `plants:poultice` | Poultice ×1 | Moss ×3, Bandage ×1 | — | Campfire (or Fireplace) | — | 4 s | Herbalism 1 | 2 | 0. Survival without tools | — |
| Campfire `resources:campfire` | Campfire ×1 | Branch ×5, Fiber ×5 | — | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Wattle `materials:wattle` | Wattle ×1 | Branch ×4 | — | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Snowman `plants:snowman` | Snowman ×1 | Snow ×6, Branch ×2, Charcoal ×1, Carrot ×1 | — | hands | — | 6 s | Craftsmanship 2 | 5 | 3. Pottery and early metalworking | — |
| Spruce wreath `plants:spruce_wreath` | Spruce wreath ×1 | Branch ×4, Cone ×2, Rowan ×3, Cord ×1 | — | hands | — | 5 s | Forage 1 | 2 | 1. Primitive tools | — |
| Spruce garland `plants:spruce_garland` | Spruce garland ×1 | Branch ×6, Cone ×3, Rowan ×4, Cord ×2 | — | hands | — | 8 s | Forage 2 | 2 | 1. Primitive tools | — |
| Boundary post `tools:boundary_post` | Boundary post ×1 | Log ×1, Branch ×2, Cord ×2 | — | hands | — | 6 s | — | 4 | 1. Primitive tools | — |
| Fence `tools:fence` | Fence ×2 | Branch ×3, Cord ×1 | — | hands | — | 3 s | — | 2 | 1. Primitive tools | — |
| Wicket `tools:wicket` | Wicket ×1 | Branch ×4, Cord ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Gate `tools:gate` | Gate ×1 | Branch ×8, Cord ×2 | — | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Woven hat `tools:fiber_hat` | Woven hat ×1 | Fiber ×4 | — | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Straw hat `tools:straw_hat` | Straw hat ×1 | Fiber ×8, Cord ×1 | — | hands | — | 6 s | Craftsmanship 2 | 2 | 1. Primitive tools | — |
| Grass cape `tools:grass_cape` | Grass cape ×1 | Fiber ×8, Cord ×2 | — | hands | — | 8 s | Forage 2 | 2 | 1. Primitive tools | — |
| Leg wraps `tools:leg_wraps` | Leg wraps ×1 | Fiber ×5, Cord ×1 | — | hands | — | 5 s | — | 2 | 1. Primitive tools | — |
| Bast shoes `tools:bast_shoes` | Bast shoes ×1 | Fiber ×4, Cord ×2 | — | hands | — | 5 s | Forage 2 | 2 | 1. Primitive tools | — |
| Fiber tunic `tools:fiber_tunic` | Fiber tunic ×1 | Fiber ×10, Cord ×1 | — | hands | — | 8 s | — | 2 | 1. Primitive tools | — |
| Fish trap `tools:fish_trap` | Fish trap ×1 | Branch ×8, Cord ×2 | — | hands | — | 8 s | Fishing 2 | 2 | 1. Primitive tools | — |
| Fishing rod `tools:fishing_rod` | Fishing rod ×1 | Branch ×2, Cord ×2, Flint ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Bait `tools:bait` | Bait ×4 | Land ×1 | — | hands | — | 2 s | — | 1 | 0. Survival without tools | Bait from a mussel `animals:bait_from_mussel` |
| Ladder `tools:ladder` | Ladder ×2 | Branch ×4, Cord ×1 | — | hands | — | 3 s | — | 2 | 1. Primitive tools | — |
| Sling `tools:cord_sling` | Sling ×1 | Cord ×2, Fiber ×2 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Pebbles `tools:sling_stone` | Pebbles ×8 | Stone ×1 | — | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Bird snare `tools:snare` | Bird snare ×1 | Branch ×2, Cord ×2 | — | hands | — | 4 s | Hunt 2 | 2 | 1. Primitive tools | — |
| Torch `tools:torch` | Torch ×1 | Branch ×1, Fiber ×2 | — | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Live trap `tools:trap` | Live trap ×1 | Branch ×6, Cord ×2 | — | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Weather vane `tools:weather_vane` | Weather vane ×1 | Log ×1, Planks ×1, Cord ×1 | — | hands | — | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Woven pouch `tools:wicker_bag` | Woven pouch ×1 | Fiber ×6, Cord ×4 | — | hands | — | 8 s | Forage 1 | 2 | 1. Primitive tools | — |
| Workbench `tools:workbench` | Workbench ×1 | Branch ×8, Cord ×2 | — | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Insect net `animals:cord_net` | Insect net ×1 | Branch ×2, Cord ×3 | — | hands | — | 5 s | Craftsmanship 1 | 2 | 1. Primitive tools | — |
| Insect frame `animals:insect_frame` | Insect frame ×2 | Planks ×1 | — | Workbench | — | 4 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Insect case `animals:insect_case` | Insect case ×1 | Planks ×3, Cord ×1 | — | Workbench | — | 8 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Big chest `tools:big_chest` | Big chest ×1 | Planks ×14, Cord ×2 | — | Workbench | — | 16 s | — | 5 | 1. Primitive tools | — |
| Bloomery `tools:bloomery` | Bloomery ×1 | Clay ×8, Stone ×10, Brick ×6 | — | Workbench | — | 14 s | Craftsmanship 3 | 5 | 3. Pottery and early metalworking | — |
| Wooden bow `tools:wooden_bow` | Wooden bow ×1 | Planks ×1, Cord ×2 | — | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Arrows `tools:arrow` | Arrow ×4 | Branch ×1, Flint ×1, Fiber ×1 | — | Workbench | — | 4 s | — | 3 | 1. Primitive tools | Bone-tipped arrows `tools:arrow_from_bone` |
| Cellar bin `tools:cellar_bin` | Cellar bin ×1 | Planks ×8, Clay ×6 | — | Workbench | — | 14 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Chest `tools:chest` | Chest ×1 | Planks ×6 | — | Workbench | — | 8 s | — | 5 | 1. Primitive tools | — |
| Bandana `tools:bandana` | Bandana ×1 | Cloth ×1 | — | Workbench | bone needle (wear 1) | 3 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Hood `tools:hood` | Hood ×1 | Cloth ×2, Cord ×1 | — | Workbench | bone needle (wear 1) | 6 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Linen shirt `tools:linen_shirt` | Linen shirt ×1 | Cloth ×3, Cord ×1 | — | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Kilt `tools:kilt` | Kilt ×1 | Cloth ×3, Cord ×1 | — | Workbench | bone needle (wear 1) | 8 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Linen trousers `tools:linen_trousers` | Linen trousers ×1 | Cloth ×3, Cord ×1 | — | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Door `tools:door` | Door ×1 | Planks ×4 | — | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Door 2×2 `tools:door_2x2` | Door 2×2 ×1 | Planks ×8 | — | Workbench | — | 8 s | Building 1 | 5 | 1. Primitive tools | — |
| Door 2×3 `tools:door_2x3` | Door 2×3 ×1 | Planks ×12 | — | Workbench | — | 10 s | Building 1 | 5 | 1. Primitive tools | — |
| Gate 3×3 `tools:door_3x3` | Gate 3×3 ×1 | Planks ×18 | — | Workbench | — | 14 s | Building 1 | 5 | 1. Primitive tools | — |
| Drying rack `tools:drying_rack` | Drying rack ×1 | Branch ×8, Cord ×3 | — | Workbench | — | 8 s | — | 3 | 1. Primitive tools | — |
| Butcher a small carcass `animals:raw_meat_from_small_carcass` | Raw meat ×1; by-product: Bone ×1 (50%); by-product: Hide ×1 (30%) | Small carcass ×1 | — | hands | — | 3 s | — | 1 | 0. Survival without tools | Butcher a carcass `animals:raw_meat_from_carcass` |
| Butcher a carcass `animals:raw_meat_from_carcass` | Raw meat ×5; by-product: Hide ×1; by-product: Bone ×3; by-product: Fat ×2; by-product: Tooth ×2 | Carcass ×1 | — | hands | knife (wear 2) | 10 s | — | 3 | 1. Primitive tools | Butcher a small carcass `animals:raw_meat_from_small_carcass` |
| Smokehouse `animals:smokehouse` | Smokehouse ×1 | Stone ×10, Clay ×4, Planks ×6, Cord ×2 | — | Workbench | — | 12 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Compost bin `plants:compost_bin` | Compost bin ×1 | Planks ×6, Branch ×4, Cord ×2 | — | Workbench | — | 10 s | Farm 2 | 5 | 1. Primitive tools | — |
| Grass bedding `tools:grass_mat` | Grass bedding ×1 | Fiber ×10, Cord ×2 | — | hands | — | 8 s | — | 2 | 1. Primitive tools | — |
| Fur sleeping bag `tools:fur_bedroll` | Fur sleeping bag ×1 | Hide ×3, Cord ×2 | — | hands | bone needle (wear 2) | 14 s | — | 4 | 1. Primitive tools | — |
| Tallow candle `tools:tallow_candle` | Tallow candle ×1 | Fat ×1, Fiber ×1 | — | hands | — | 3 s | — | 4 | 1. Primitive tools | — |
| Pumpkin lantern `plants:pumpkin_lantern` | Pumpkin lantern ×1 | Pumpkin ×1, Tallow candle ×1 | — | hands | knife | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Canvas backpack `tools:canvas_backpack` | Canvas backpack ×1 | Cloth ×4, Leather ×2, Cord ×2 | — | hands | bone needle (wear 3) | 14 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Carved hare `tools:figurine_hare` | Carved hare ×1 | Log ×1 | — | hands | knife | 6 s | Craftsmanship 1 | 4 | 1. Primitive tools | — |
| Carved duck `tools:figurine_duck` | Carved duck ×1 | Log ×1 | — | hands | knife | 6 s | Craftsmanship 2 | 4 | 1. Primitive tools | — |
| Carved horse `tools:figurine_horse` | Carved horse ×1 | Log ×1 | — | hands | knife | 8 s | Craftsmanship 3 | 4 | 1. Primitive tools | — |
| Carved figure `tools:figurine_person` | Carved figure ×1 | Log ×1 | — | hands | knife | 8 s | Craftsmanship 4 | 4 | 1. Primitive tools | — |
| Carved fox `tools:figurine_fox` | Carved fox ×1 | Log ×1 | — | hands | knife | 10 s | Craftsmanship 5 | 4 | 1. Primitive tools | — |
| Carved deer `tools:figurine_deer` | Carved deer ×1 | Log ×1 | — | hands | knife | 10 s | Craftsmanship 6 | 4 | 1. Primitive tools | — |
| Carved bear `tools:figurine_bear` | Carved bear ×1 | Log ×1 | — | hands | knife | 12 s | Craftsmanship 7 | 4 | 1. Primitive tools | — |
| Figurine shelf `tools:figurine_shelf` | Figurine shelf ×1 | Planks ×3 | — | Workbench | — | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Fireplace `tools:fireplace` | Fireplace ×1 | Brick ×8, Stone ×4, Clay ×2 | — | Workbench | — | 10 s | Craftsmanship 3 | 5 | 3. Pottery and early metalworking | — |
| Floating lanterns `tools:floating_lantern` | Floating lantern ×2 | Cloth ×1, Branch ×2, Tallow candle ×1 | — | hands | — | 5 s | Craftsmanship 2 | 7 | 2. Wood, bone and leather | — |
| Forge `tools:forge` | Forge ×1 | Brick ×12, Stone ×8, Clay ×4 | — | Workbench | — | 12 s | Craftsmanship 2 | 5 | 3. Pottery and early metalworking | — |
| Anvil `tools:anvil` | Anvil ×1 | Iron ingot ×5, Log ×1 | — | Workbench | — | 10 s | Smithing 7 | 13 | 5. Iron | — |
| Gold block `materials:gold_block` | Gold block ×1 | Gold ingot ×3 | — | Anvil | — | 5 s | Smithing 8 | 14 | 5. Iron | — |
| Platinum block `materials:platinum_block` | Platinum block ×1 | Platinum ingot ×3 | — | Anvil | — | 5 s | Smithing 10 | 14 | 5. Iron | — |
| Silver block `materials:silver_block` | Silver block ×1 | Silver ingot ×3 | — | Anvil | — | 5 s | Smithing 8 | 14 | 5. Iron | — |
| Bellows `tools:bellows` | Bellows ×1 | Leather ×2, Planks ×4, Cord ×1 | — | Workbench | — | 10 s | Smithing 4 | 5 | 2. Wood, bone and leather | — |
| Glass jar `tools:glow_lamp_empty` | Glass jar ×1 | Glass ×2, Cord ×1 | — | Workbench | — | 6 s | Craftsmanship 4 | 7 | 3. Pottery and early metalworking | — |
| Mushroom lamp `tools:glow_lamp` | Mushroom lamp ×1 | Glass jar ×1, Glowing mushroom ×4 | — | hands | — | 2 s | Craftsmanship 4 | 8 | 3. Pottery and early metalworking | — |
| Hatch `tools:hatch` | Hatch ×1 | Planks ×3 | — | Workbench | — | 4 s | — | 5 | 1. Primitive tools | — |
| Hatch 2×2 `tools:hatch_2x2` | Hatch 2×2 ×1 | Planks ×10 | — | Workbench | — | 8 s | Building 1 | 5 | 1. Primitive tools | — |
| Fur hat `tools:fur_hat` | Fur hat ×1 | Hide ×1, Cord ×1 | — | Workbench | bone needle (wear 1) | 6 s | — | 4 | 1. Primitive tools | — |
| Fur coat `tools:fur_coat` | Fur coat ×1 | Hide ×3, Leather ×1, Cord ×2 | — | Workbench | bone needle (wear 3) | 16 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather trousers `tools:leather_trousers` | Leather trousers ×1 | Leather ×2, Cord ×1 | — | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Fur boots `tools:fur_boots` | Fur boots ×1 | Hide ×1, Leather ×1, Cord ×1 | — | Workbench | bone needle (wear 2) | 8 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather hat `tools:leather_hat` | Leather hat ×1 | Leather ×1, Cord ×1 | — | Workbench | bone needle (wear 1) | 6 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather vest `tools:leather_vest` | Leather vest ×1 | Leather ×2, Cord ×2 | — | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather apron `tools:apron` | Leather apron ×1 | Leather ×2, Cord ×1 | — | Workbench | bone needle (wear 1) | 6 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Sandals `tools:sandals` | Sandals ×1 | Leather ×1, Cord ×2 | — | Workbench | bone needle (wear 1) | 5 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Moccasins `tools:moccasins` | Moccasins ×1 | Leather ×2, Cord ×1 | — | Workbench | bone needle (wear 1) | 7 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| High boots `tools:high_boots` | High boots ×1 | Leather ×3, Cord ×1 | — | Workbench | bone needle (wear 2) | 12 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Stone hoe `tools:stone_hoe` | Stone hoe ×1 | Flint ×1, Branch ×1, Cord ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper hoe `tools:copper_hoe` | Copper hoe ×1 | Copper ingot ×1, Planks ×1 | — | Workbench | — | 5 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Iron hoe `tools:iron_hoe` | Iron hoe ×1 | Iron ingot ×1, Planks ×1 | — | Anvil | — | 5 s | Smithing 7 | 14 | 5. Iron | — |
| Ice pick `tools:ice_pick` | Ice pick ×1 | Branch ×2, Stone ×2, Cord ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Ice auger `tools:ice_auger` | Ice auger ×1 | Copper ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Fishing 2 | 7 | 3. Pottery and early metalworking | — |
| Winter rod `tools:winter_rod` | Winter rod ×1 | Branch ×1, Cord ×2, Flint ×1 | — | hands | — | 4 s | Fishing 2 | 2 | 1. Primitive tools | — |
| Pipe `tools:pipe` | Pipe ×1 | Branch ×1 | — | hands | knife | 4 s | Craftsmanship 1 | 3 | 1. Primitive tools | — |
| Drum `tools:drum` | Drum ×1 | Planks ×2, Hide ×1, Cord ×1 | — | Workbench | — | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Gusli `tools:gusli` | Gusli ×1 | Planks ×3, Cord ×2 | — | Workbench | — | 8 s | Craftsmanship 5 | 5 | 1. Primitive tools | — |
| Shell beads `tools:shell_beads` | Shell beads ×1 | Seashell ×6, Cord ×1 | — | hands | knife | 6 s | — | 3 | 1. Primitive tools | — |
| Tooth necklace `tools:tooth_necklace` | Tooth necklace ×1 | Tooth ×4, Cord ×1 | — | hands | knife | 6 s | — | 4 | 1. Primitive tools | — |
| Bone amulet `tools:bone_amulet` | Bone amulet ×1 | Bone ×1, Cord ×1 | — | hands | knife | 8 s | — | 3 | 1. Primitive tools | — |
| Braided bracelet `tools:bracelet` | Braided bracelet ×1 | Cord ×2 | — | hands | — | 3 s | Forage 1 | 2 | 1. Primitive tools | — |
| Copper ring `tools:copper_ring` | Copper ring ×1 | Copper ingot ×1 | — | Workbench | — | 5 s | Craftsmanship 6 | 7 | 3. Pottery and early metalworking | — |
| Feather ornament `tools:hair_feather` | Feather ornament ×1 | Feather ×1, Cord ×1 | — | hands | — | 2 s | — | 2 | 1. Primitive tools | — |
| Kiln `tools:kiln` | Kiln ×1 | Stone ×8, Clay ×4 | — | Workbench | — | 10 s | — | 3 | 1. Primitive tools | — |
| Leather bag `tools:leather_bag` | Leather bag ×1 | Leather ×3, Cord ×2 | — | hands | bone needle (wear 2) | 10 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather sling `tools:leather_sling` | Leather sling ×1 | Leather ×1, Cord ×1 | — | hands | bone needle (wear 1) | 5 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Loom `tools:loom` | Loom ×1 | Planks ×6, Branch ×4, Cord ×4 | — | Workbench | — | 10 s | — | 5 | 1. Primitive tools | — |
| Poncho `animals:poncho` | Poncho ×1 | Fluffy yarn ×8 | — | Workbench | bone needle (wear 2) | 12 s | — | 4 | 1. Primitive tools | — |
| Table `tools:table` | Table ×1 | Planks ×4 | — | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Stool `tools:stool` | Stool ×1 | Planks ×2 | — | Workbench | — | 3 s | — | 5 | 1. Primitive tools | — |
| Bed `tools:wooden_bed` | Bed ×1 | Planks ×6, Cloth ×2 | — | Workbench | — | 8 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Cupboard `tools:cupboard` | Cupboard ×1 | Planks ×6 | — | Workbench | — | 8 s | — | 5 | 1. Primitive tools | — |
| Wide cupboard `tools:wide_cupboard` | Wide cupboard ×1 | Planks ×10 | — | Workbench | — | 12 s | — | 5 | 1. Primitive tools | — |
| Barrel `tools:barrel` | Barrel ×1 | Planks ×4, Cord ×2 | — | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Rug `tools:rug` | Rug ×1 | Cloth ×2 | — | Loom | — | 5 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Chair `tools:wooden_chair` | Chair ×1 | Planks ×3 | — | Workbench | — | 4 s | — | 5 | 1. Primitive tools | — |
| Bench `tools:wooden_bench` | Bench ×1 | Planks ×4 | — | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Hide rug `tools:hide_rug` | Hide rug ×1 | Hide ×2 | — | Workbench | — | 4 s | — | 3 | 1. Primitive tools | — |
| Hide on the wall `tools:wall_hide` | Hide on the wall ×1 | Hide ×1, Branch ×2, Cord ×1 | — | Workbench | — | 4 s | — | 3 | 1. Primitive tools | — |
| Brine tub `tools:brine_tub` | Brine tub ×1 | Planks ×4, Cord ×2, Stone ×1 | — | Workbench | — | 7 s | — | 5 | 1. Primitive tools | — |
| Stone bench `tools:stone_bench` | Stone bench ×1 | Cut stone ×6 | — | Workbench | — | 8 s | Digging 3 | 4 | 1. Primitive tools | — |
| Stone table `tools:stone_table` | Stone table ×1 | Cut stone ×10 | — | Workbench | — | 12 s | Digging 3 | 4 | 1. Primitive tools | — |
| Stone bed `tools:stone_bed` | Stone bed ×1 | Cut stone ×10, Cloth ×2 | — | Workbench | — | 12 s | Digging 3 | 7 | 2. Wood, bone and leather | — |
| Iron chair `tools:iron_chair` | Iron chair ×1 | Iron ingot ×3, Cloth ×1 | — | Anvil | — | 8 s | Smithing 8 | 14 | 5. Iron | — |
| Iron bed `tools:iron_bed` | Iron bed ×1 | Iron ingot ×6, Cloth ×2 | — | Anvil | — | 14 s | Smithing 8 | 14 | 5. Iron | — |
| Safe `tools:iron_safe` | Safe ×1 | Iron ingot ×10 | — | Anvil | — | 16 s | Smithing 10 | 14 | 5. Iron | — |
| Dutch stove `tools:brick_stove` | Dutch stove ×1 | Brick ×12, Iron ingot ×1, Clay ×2 | — | Workbench | — | 12 s | Craftsmanship 9 | 13 | 5. Iron | — |
| Door wreath `tools:door_wreath` | Door wreath ×1 | Branch ×3, Cord ×1 | — | hands | — | 3 s | Forage 1 | 2 | 1. Primitive tools | — |
| Bookcase `tools:bookcase` | Bookcase ×1 | Planks ×6 | — | Workbench | — | 8 s | — | 5 | 1. Primitive tools | — |
| Wide bookcase `tools:wide_bookcase` | Wide bookcase ×1 | Planks ×10 | — | Workbench | — | 12 s | — | 5 | 1. Primitive tools | — |
| Wall shelf `tools:wall_shelf` | Wall shelf ×1 | Planks ×2, Cord ×1 | — | Workbench | — | 3 s | — | 5 | 1. Primitive tools | — |
| Small canvas `tools:canvas_small` | Small canvas ×1 | Cloth ×1, Planks ×1 | — | Workbench | — | 4 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Wide canvas `tools:canvas_wide` | Wide canvas ×1 | Cloth ×2, Planks ×2 | — | Workbench | — | 5 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Tall canvas `tools:canvas_tall` | Tall canvas ×1 | Cloth ×2, Planks ×2 | — | Workbench | — | 5 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Large canvas `tools:canvas_large` | Large canvas ×1 | Cloth ×3, Planks ×3 | — | Workbench | — | 6 s | Craftsmanship 5 | 7 | 2. Wood, bone and leather | — |
| Tiny canvas `tools:canvas_mini` | Tiny canvas ×4 | Cloth ×1, Planks ×1 | — | Workbench | — | 3 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Strip canvas `tools:canvas_mini_wide` | Strip canvas ×2 | Cloth ×1, Planks ×1 | — | Workbench | — | 3 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Narrow canvas `tools:canvas_mini_tall` | Narrow canvas ×2 | Cloth ×1, Planks ×1 | — | Workbench | — | 3 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Potter's wheel `tools:potters_wheel` | Potter's wheel ×1 | Planks ×4, Stone ×4, Branch ×2 | — | Workbench | — | 8 s | — | 5 | 1. Primitive tools | — |
| Raw pot `tools:raw_pot` | Raw pot ×1 | Clay ×3 | — | Potter's wheel | — | 5 s | — | 6 | 1. Primitive tools | — |
| Raw crucible `materials:raw_crucible` | Raw crucible ×1 | Clay ×3, Sand ×1 | — | Potter's wheel | — | 5 s | — | 6 | 1. Primitive tools | — |
| Stone axe `tools:stone_axe` | Stone axe ×1 | Flint ×1, Branch ×2, Cord ×1 | — | Workbench | — | 5 s | — | 3 | 1. Primitive tools | — |
| Copper axe `tools:copper_axe` | Copper axe ×1 | Copper ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze axe `tools:bronze_axe` | Bronze axe ×1 | Bronze ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron axe `tools:iron_axe` | Iron axe ×1 | Iron ingot ×2, Planks ×1 | — | Anvil | — | 6 s | Smithing 7 | 14 | 5. Iron | — |
| Steel axe `tools:steel_axe` | Steel axe ×1 | Steel ingot ×2, Planks ×1 | — | Anvil | — | 6 s | Smithing 9 | 14 | 6. Steel | — |
| Bell `tools:bell` | Bell ×1 | Bronze ingot ×4, Planks ×4, Cord ×1 | — | Workbench | — | 12 s | Craftsmanship 10 | 10 | 4. Bronze | — |
| Raft `tools:raft` | Raft ×1 | Log ×6, Cord ×4 | — | hands | — | 10 s | Chopping 1 | 4 | 1. Primitive tools | — |
| Rowing boat `tools:boat` | Rowing boat ×1 | Planks ×15, Tar ×2 | — | Workbench | — | 20 s | Craftsmanship 7 | 9 | 3. Pottery and early metalworking | — |
| Composite bow `tools:composite_bow` | Composite bow ×1 | Wooden bow ×1, Bone ×2, Bone glue ×1, Leather ×1 | — | Workbench | — | 10 s | Craftsmanship 8 | 9 | 3. Pottery and early metalworking | — |
| Bone-tipped arrows `tools:arrow_from_bone` | Arrow ×4 | Branch ×1, Bone ×1, Fiber ×1 | — | Workbench | — | 4 s | — | 3 | 1. Primitive tools | Arrows `tools:arrow` |
| Flint knife `tools:flint_knife` | Flint knife ×1 | Flint ×1, Branch ×1, Cord ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper knife `tools:copper_knife` | Copper knife ×1 | Copper ingot ×1, Planks ×1 | — | Workbench | — | 5 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze knife `tools:bronze_knife` | Bronze knife ×1 | Bronze ingot ×1, Planks ×1 | — | Workbench | — | 5 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron knife `tools:iron_knife` | Iron knife ×1 | Iron ingot ×1, Planks ×1 | — | Anvil | — | 5 s | Smithing 7 | 14 | 5. Iron | — |
| Steel knife `tools:steel_knife` | Steel knife ×1 | Steel ingot ×1, Planks ×1 | — | Anvil | — | 5 s | Smithing 9 | 14 | 6. Steel | — |
| Lantern `tools:lantern` | Lantern ×1 | Glass ×2, Copper ingot ×1, Tar ×1 | — | Workbench | — | 8 s | Craftsmanship 4 | 9 | 3. Pottery and early metalworking | — |
| Bone needle `tools:bone_needle` | Bone needle ×1 | Bone ×1 | — | hands | knife (wear 1) | 3 s | — | 3 | 1. Primitive tools | — |
| Copper needle `tools:copper_needle` | Copper needle ×4 | Copper ingot ×1 | — | Workbench | — | 4 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze needle `tools:bronze_needle` | Bronze needle ×4 | Bronze ingot ×1 | — | Workbench | — | 4 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron needle `tools:iron_needle` | Iron needle ×4 | Iron ingot ×1 | — | Anvil | — | 4 s | Smithing 7 | 14 | 5. Iron | — |
| Steel needle `tools:steel_needle` | Steel needle ×4 | Steel ingot ×1 | — | Anvil | — | 4 s | Smithing 9 | 14 | 6. Steel | — |
| Compass `tools:compass` | Compass ×1 | Iron needle ×1, Copper ingot ×1, Glass ×1 | — | Anvil | — | 8 s | Smithing 8 | 15 | 5. Iron | — |
| Raw oil lamp `tools:raw_oil_lamp` | Raw oil lamp ×1 | Clay ×2 | — | Potter's wheel | — | 4 s | Craftsmanship 2 | 6 | 1. Primitive tools | — |
| Stone pickaxe `tools:stone_pickaxe` | Stone pickaxe ×1 | Flint ×2, Branch ×2, Cord ×1 | — | Workbench | — | 6 s | — | 3 | 1. Primitive tools | — |
| Wooden pickaxe `tools:wooden_pickaxe` | Wooden pickaxe ×1 | Branch ×3, Cord ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper pickaxe `tools:copper_pickaxe` | Copper pickaxe ×1 | Copper ingot ×3, Planks ×1 | — | Workbench | — | 7 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze pickaxe `tools:bronze_pickaxe` | Bronze pickaxe ×1 | Bronze ingot ×3, Planks ×1 | — | Workbench | — | 7 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron pickaxe `tools:iron_pickaxe` | Iron pickaxe ×1 | Iron ingot ×3, Planks ×1 | — | Anvil | — | 7 s | Smithing 7 | 14 | 5. Iron | — |
| Steel pickaxe `tools:steel_pickaxe` | Steel pickaxe ×1 | Steel ingot ×3, Planks ×1 | — | Anvil | — | 7 s | Smithing 9 | 14 | 6. Steel | — |
| Amber pendant `tools:amber_pendant` | Amber pendant ×1 | Amber ×1, Cord ×1 | — | hands | knife | 5 s | — | 3 | 1. Primitive tools | — |
| Gold ring `tools:gold_ring` | Gold ring ×1 | Gold ingot ×1 | — | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Silver ring `tools:silver_ring` | Silver ring ×1 | Silver ingot ×1 | — | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Crystal pendant `tools:crystal_pendant` | Crystal pendant ×1 | Crystal ×1, Silver ingot ×1, Cord ×1 | — | Anvil | — | 8 s | Smithing 8 | 14 | 5. Iron | — |
| Gold circlet `tools:gold_circlet` | Gold circlet ×1 | Gold ingot ×1, Crystal ×1 | — | Anvil | — | 8 s | Smithing 10 | 14 | 5. Iron | — |
| Gold goblet `tools:gold_goblet` | Gold goblet ×1 | Gold ingot ×2 | — | Anvil | — | 8 s | Smithing 10 | 14 | 5. Iron | — |
| Silver goblet `tools:silver_goblet` | Silver goblet ×1 | Silver ingot ×2 | — | Anvil | — | 8 s | Smithing 10 | 14 | 5. Iron | — |
| Rain barrel `tools:rain_barrel` | Rain barrel ×1 | Planks ×5, Cord ×2 | — | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Rain catcher `tools:rain_catcher` | Rain catcher ×1 | Branch ×4, Leather ×2, Cord ×2 | — | Workbench | — | 8 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Stone scythe `tools:stone_scythe` | Stone scythe ×1 | Flint ×2, Branch ×2, Cord ×2 | — | Workbench | — | 6 s | — | 3 | 1. Primitive tools | — |
| Wooden scythe `tools:wooden_scythe` | Wooden scythe ×1 | Branch ×3, Cord ×2 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper scythe `tools:copper_scythe` | Copper scythe ×1 | Copper ingot ×2, Planks ×2 | — | Workbench | — | 7 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze scythe `tools:bronze_scythe` | Bronze scythe ×1 | Bronze ingot ×2, Planks ×2 | — | Workbench | — | 7 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron scythe `tools:iron_scythe` | Iron scythe ×1 | Iron ingot ×2, Planks ×2 | — | Anvil | — | 7 s | Smithing 7 | 14 | 5. Iron | — |
| Steel scythe `tools:steel_scythe` | Steel scythe ×1 | Steel ingot ×2, Planks ×2 | — | Anvil | — | 7 s | Smithing 9 | 14 | 6. Steel | — |
| Wooden shovel `tools:wooden_shovel` | Wooden shovel ×1 | Planks ×2, Branch ×1 | — | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Copper shovel `tools:copper_shovel` | Copper shovel ×1 | Copper ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze shovel `tools:bronze_shovel` | Bronze shovel ×1 | Bronze ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron shovel `tools:iron_shovel` | Iron shovel ×1 | Iron ingot ×2, Planks ×1 | — | Anvil | — | 6 s | Smithing 7 | 14 | 5. Iron | — |
| Steel shovel `tools:steel_shovel` | Steel shovel ×1 | Steel ingot ×2, Planks ×1 | — | Anvil | — | 6 s | Smithing 9 | 14 | 6. Steel | — |
| Stone sickle `tools:stone_sickle` | Stone sickle ×1 | Flint ×2, Branch ×1, Cord ×1 | — | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper sickle `tools:copper_sickle` | Copper sickle ×1 | Copper ingot ×1, Branch ×1 | — | Workbench | — | 5 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Iron sickle `tools:iron_sickle` | Iron sickle ×1 | Iron ingot ×1, Branch ×1 | — | Anvil | — | 5 s | Smithing 7 | 14 | 5. Iron | — |
| Sign `tools:sign` | Sign ×1 | Planks ×1, Branch ×1 | — | hands | — | 3 s | — | 5 | 1. Primitive tools | — |
| Signpost `tools:signpost` | Signpost ×1 | Planks ×1, Branch ×2 | — | hands | — | 4 s | — | 5 | 1. Primitive tools | — |
| Wall board `tools:notice_board` | Wall board ×1 | Planks ×3 | — | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Snowshoes `tools:snowshoes` | Snowshoes ×1 | Branch ×4, Hide ×1, Cord ×2 | — | hands | — | 8 s | Craftsmanship 1 | 2 | 1. Primitive tools | — |
| Flint spear `tools:flint_spear` | Flint spear ×1 | Branch ×2, Flint ×1, Cord ×1 | — | hands | — | 5 s | — | 2 | 1. Primitive tools | — |
| Bronze spear `tools:bronze_spear` | Bronze spear ×1 | Bronze ingot ×1, Planks ×1 | — | Workbench | — | 5 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron spear `tools:iron_spear` | Iron spear ×1 | Iron ingot ×1, Planks ×1 | — | Anvil | — | 5 s | Smithing 7 | 14 | 5. Iron | — |
| Sundial `tools:sundial` | Sundial ×1 | Cut stone ×3, Copper ingot ×1 | — | Workbench | — | 10 s | Digging 4 | 7 | 3. Pottery and early metalworking | — |
| Wooden sword `tools:wooden_sword` | Wooden sword ×1 | Branch ×2, Cord ×1 | — | hands | — | 5 s | — | 2 | 1. Primitive tools | — |
| Stone sword `tools:stone_sword` | Stone sword ×1 | Flint ×2, Branch ×1, Cord ×1 | — | Workbench | — | 5 s | — | 3 | 1. Primitive tools | — |
| Copper sword `tools:copper_sword` | Copper sword ×1 | Copper ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze sword `tools:bronze_sword` | Bronze sword ×1 | Bronze ingot ×2, Planks ×1 | — | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron sword `tools:iron_sword` | Iron sword ×1 | Iron ingot ×2, Planks ×1 | — | Anvil | — | 6 s | Smithing 7 | 14 | 5. Iron | — |
| Steel sword `tools:steel_sword` | Steel sword ×1 | Steel ingot ×2, Planks ×1 | — | Anvil | — | 6 s | Smithing 9 | 14 | 6. Steel | — |
| Candlestick `tools:table_candle` | Candlestick ×1 | Iron ingot ×1, Tallow candle ×1 | — | Anvil | — | 4 s | Smithing 7 | 14 | 5. Iron | — |
| Bouquet `plants:bouquet` | Bouquet ×1 | Wild flowers ×5, Fiber ×1 | — | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Wreath of wild flowers `plants:wild_wreath` | Wreath of wild flowers ×1 | Wild flowers ×6, Fiber ×1 | — | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Vase with a bouquet `plants:table_vase_from_bouquet` | Vase of flowers ×1 | Clay pot ×1, Bouquet ×1 | — | hands | — | 2 s | Forage 1 | 8 | 3. Pottery and early metalworking | Vase of flowers `plants:table_vase` |
| Bread in a bowl `plants:table_bread` | Bread in a bowl ×1 | Planks ×1, Flatbread ×2 | — | Workbench | — | 3 s | Craftsmanship 4 | 5 | 3. Pottery and early metalworking | — |
| Flower wreath `plants:flower_wreath` | Flower wreath ×1 | Evening primrose flowers ×6, Fiber ×1 | — | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Framed flower `plants:flower_frame` | Framed flower ×1 | Evening primrose flowers ×1, Planks ×1 | — | Workbench | — | 3 s | Forage 3 | 5 | 1. Primitive tools | — |
| Vase of flowers `plants:table_vase` | Vase of flowers ×1 | Clay pot ×1, Evening primrose flowers ×2 | — | hands | — | 2 s | Forage 3 | 8 | 3. Pottery and early metalworking | Vase with a bouquet `plants:table_vase_from_bouquet` |
| Hand quern `plants:quern` | Hand quern ×1 | Cut stone ×2, Planks ×1, Branch ×1 | — | Workbench | — | 8 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Tar torch `tools:tar_torch` | Tar torch ×1 | Branch ×1, Cloth ×1, Tar ×1 | — | hands | — | 3 s | Craftsmanship 2 | 9 | 3. Pottery and early metalworking | — |
| Tarred cloak `tools:tarred_cloak` | Tarred cloak ×1 | Cloth ×3, Tar ×2, Cord ×1 | — | Workbench | bone needle (wear 2) | 12 s | Craftsmanship 3 | 9 | 3. Pottery and early metalworking | — |
| Hide tent `tools:hide_tent` | Hide tent ×1 | Hide ×3, Cord ×2, Branch ×3 | — | hands | — | 12 s | Craftsmanship 1 | 2 | 1. Primitive tools | — |
| Canvas tent `tools:tent` | Canvas tent ×1 | Cloth ×4, Cord ×2, Branch ×3 | — | hands | bone needle (wear 2) | 14 s | Craftsmanship 2 | 7 | 2. Wood, bone and leather | — |
| Straw target `tools:straw_target` | Straw target ×1 | Fiber ×12, Cord ×2, Planks ×2 | — | Workbench | — | 10 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Straw dummy `tools:straw_dummy` | Straw dummy ×1 | Log ×2, Fiber ×10, Cord ×2 | — | Workbench | — | 10 s | Craftsmanship 1 | 4 | 1. Primitive tools | — |
| Watering can `tools:watering_can` | Watering can ×1 | Planks ×3, Cord ×1 | — | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Waterskin `tools:waterskin` | Waterskin ×1 | Leather ×1, Cord ×1 | — | hands | bone needle (wear 1) | 6 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Bait from a mussel `animals:bait_from_mussel` | Bait ×4; by-product: Pearl ×1 (4%) | Pearl mussel ×1 | — | hands | knife | 2 s | — | 3 | 1. Primitive tools | Bait `tools:bait` |
| Pearl necklace `animals:pearl_necklace` | Pearl necklace ×1 | Pearl ×6, Cord ×1 | — | hands | knife | 6 s | Craftsmanship 3 | 3 | 1. Primitive tools | — |
| Pearl ring `animals:pearl_ring` | Pearl ring ×1 | Pearl ×1, Silver ingot ×1 | — | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Dye vat `plants:dye_vat` | Dye vat ×1; by-product: Waterskin ×1 | Planks ×6, Cord ×2, Waterskin with water ×1 | — | Workbench | — | 8 s | Craftsmanship 3 | 6 | 2. Wood, bone and leather | — |
| Fermenting barrel `plants:fermenting_barrel` | Fermenting barrel ×1 | Planks ×6, Branch ×4, Cord ×2 | — | Workbench | — | 12 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Log hive `plants:log_hive` | Log hive ×1 | Log ×1, Planks ×1, Cord ×1 | — | hands | axe (wear 2) | 14 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Frame hive `plants:frame_hive` | Frame hive ×1 | Planks ×8, Branch ×2, Cord ×1 | — | Workbench | — | 16 s | Building 2 | 5 | 1. Primitive tools | — |
| Smoker `plants:smoker` | Smoker ×1 | Clay pot ×1, Fiber ×3, Branch ×1 | — | hands | — | 4 s | Craftsmanship 1 | 8 | 3. Pottery and early metalworking | — |
| Wax candle `plants:wax_candle` | Wax candle ×1 | Beeswax ×1, Fiber ×1 | — | hands | — | 3 s | Craftsmanship 1 | 7 | 1. Primitive tools | — |
| Crayfish trap `tools:crayfish_trap` | Crayfish trap ×1 | Branch ×6, Cord ×3 | — | hands | — | 8 s | Fishing 3 | 2 | 1. Primitive tools | — |
| Well `tools:well` | Well ×1 | Stone ×16, Log ×2, Planks ×6, Cord ×3 | — | Workbench | — | 16 s | Digging 2 | 5 | 1. Primitive tools | — |
| Bucket `tools:bucket` | Bucket ×1 | Planks ×3, Cord ×1 | — | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Wind chime `tools:wind_chime` | Wind chime ×1 | Copper ingot ×1, Planks ×2, Cord ×1 | — | Workbench | — | 8 s | Craftsmanship 2 | 7 | 3. Pottery and early metalworking | Wind chime of shells `tools:wind_chime_from_seashell` |
| Wind chime of shells `tools:wind_chime_from_seashell` | Wind chime ×1 | Seashell ×6, Driftwood ×2, Cord ×1 | — | hands | — | 6 s | Craftsmanship 1 | 2 | 1. Primitive tools | Wind chime `tools:wind_chime` |
| Window `tools:window` | Window ×1 | Planks ×1, Glass ×2 | — | Workbench | — | 4 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 1×2 `tools:window_1x2` | Window 1×2 ×1 | Planks ×2, Glass ×4 | — | Workbench | — | 5 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 2×1 `tools:window_2x1` | Window 2×1 ×1 | Planks ×2, Glass ×4 | — | Workbench | — | 5 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 2×2 `tools:window_2x2` | Window 2×2 ×1 | Planks ×3, Glass ×8 | — | Workbench | — | 7 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 3×2 `tools:window_3x2` | Window 3×2 ×1 | Planks ×4, Glass ×12 | — | Workbench | — | 9 s | Building 3 | 7 | 3. Pottery and early metalworking | — |

## Refining (`refine`)

| Recipe | Makes | Uses up | In the bag | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|---|
| Cord `materials:cord` | Cord ×1 | Fiber ×3 | — | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Log wall `materials:log_wall` | Log wall ×2 | Log ×1 | — | hands | axe | 3 s | Chopping 1 | 4 | 1. Primitive tools | — |
| Cut stone `materials:cut_stone` | Cut stone ×1 | Stone ×2 | — | Workbench | pickaxe | 4 s | Digging 1 | 3 | 1. Primitive tools | — |
| Setts `materials:paving` | Setts ×2 | Cut stone ×1 | — | Workbench | pickaxe | 3 s | Building 2 | 4 | 1. Primitive tools | — |
| Jerky `animals:jerky` | Jerky ×1 | Raw meat ×1 | — | Drying rack | — | 10 s | Craftsmanship 1 | 4 | 2. Wood, bone and leather | — |
| Salted meat `animals:salted_meat` | Salted meat ×2 | Raw meat ×2, Salt ×1 | — | hands | — | 4 s | Cook 1 | 2 | 0. Survival without tools | Meat in vinegar `plants:salted_meat_from_raw_meat` |
| Salted fish `animals:salted_fish_from_roach` | Salted fish ×2 | Roach ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Salted fish `animals:salted_fish_from_pike` | Salted fish ×2 | Pike ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Salted fish `animals:salted_fish_from_salmon` | Salted fish ×2 | Salmon ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Salted fish `animals:salted_fish_from_cod` | Salted fish ×2 | Cod ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Salted fish `animals:salted_fish_from_parrotfish` | Salted fish ×2 | Parrotfish ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Salted fish `animals:salted_fish_from_catfish` | Salted fish ×2 | Catfish ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Salted fish `animals:salted_fish_from_perch` | Salted fish ×2 | Perch ×2, Salt ×1 | — | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Leather `materials:leather` | Leather ×1 | Hide ×1, Fat ×1 | — | Drying rack | — | 12 s | Craftsmanship 1 | 4 | 2. Wood, bone and leather | — |
| Puffball powder `plants:puffball_powder` | Puffball powder ×2 | Puffball ×1 | — | Drying rack | — | 8 s | Herbalism 4 | 4 | 2. Wood, bone and leather | — |
| Plank of driftwood `resources:planks_from_driftwood` | Planks ×1 | Driftwood ×1 | — | Workbench | axe | 2 s | — | 4 | 1. Primitive tools | Planks `tools:planks` |
| Dried seaweed `resources:dried_seaweed` | Dried seaweed ×1 | Seaweed ×2 | — | Drying rack | — | 6 s | Craftsmanship 1 | 4 | 2. Wood, bone and leather | — |
| Compost from rot `plants:compost_from_rot` | Compost ×2 | Rot ×4 | — | Compost bin | — | 30 s | Farm 2 | 6 | 1. Primitive tools | Compost from seaweed `plants:compost_from_seaweed`, Compost from grass `plants:compost_from_fiber` |
| Compost from seaweed `plants:compost_from_seaweed` | Compost ×1 | Seaweed ×3 | — | Compost bin | — | 30 s | Farm 2 | 6 | 1. Primitive tools | Compost from rot `plants:compost_from_rot`, Compost from grass `plants:compost_from_fiber` |
| Compost from grass `plants:compost_from_fiber` | Compost ×1 | Fiber ×10 | — | Compost bin | — | 40 s | Farm 2 | 6 | 1. Primitive tools | Compost from rot `plants:compost_from_rot`, Compost from seaweed `plants:compost_from_seaweed` |
| Coarse cloth `tools:cloth_from_cord` | Cloth ×1 | Cord ×4 | — | Loom | — | 6 s | Craftsmanship 1 | 6 | 2. Wood, bone and leather | Cloth from yarn `animals:cloth_from_wool_yarn`, Linen cloth `plants:cloth` |
| Fluffy yarn `animals:wool_yarn` | Fluffy yarn ×1 | Hare fluff ×3 | — | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Cloth from yarn `animals:cloth_from_wool_yarn` | Cloth ×2 | Fluffy yarn ×4 | — | Loom | — | 6 s | Craftsmanship 1 | 6 | 2. Wood, bone and leather | Coarse cloth `tools:cloth_from_cord`, Linen cloth `plants:cloth` |
| Linen thread `plants:linen_thread` | Linen thread ×1 | Flax stems ×3 | — | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Linen cloth `plants:cloth` | Cloth ×2 | Linen thread ×4 | — | Loom | — | 6 s | Craftsmanship 1 | 6 | 2. Wood, bone and leather | Coarse cloth `tools:cloth_from_cord`, Cloth from yarn `animals:cloth_from_wool_yarn` |
| Planks `tools:planks` | Planks ×2 | Log ×1 | — | Workbench | axe | 3 s | — | 4 | 1. Primitive tools | Plank of driftwood `resources:planks_from_driftwood` |
| Deck boards `tools:boardwalk` | Deck boards ×2 | Planks ×1 | — | Workbench | axe | 2 s | Building 1 | 5 | 1. Primitive tools | — |
| Flour `plants:flour` | Flour ×1 | Seed ×4 | — | hands | — | 4 s | — | 1 | 0. Survival without tools | Flour on the quern `plants:flour_from_grain`, Acorn flour `plants:flour_from_roasted_acorns` |
| Flour on the quern `plants:flour_from_grain` | Flour ×2 | Seed ×4 | — | Hand quern | — | 2 s | — | 6 | 1. Primitive tools | Flour `plants:flour`, Acorn flour `plants:flour_from_roasted_acorns` |
| Acorn flour `plants:flour_from_roasted_acorns` | Flour ×1 | Roasted acorns ×3 | — | Hand quern | — | 2 s | — | 9 | 3. Pottery and early metalworking | Flour `plants:flour`, Flour on the quern `plants:flour_from_grain` |
| Sunflower oil `plants:sunflower_oil` | Sunflower oil ×1 | Sunflower seeds ×10 | — | Hand quern | — | 4 s | Cook 2 | 6 | 1. Primitive tools | — |
| Slate `materials:roof_slate` | Slate ×1 | Stone ×1 | — | Workbench | pickaxe | 4 s | Digging 1 | 3 | 1. Primitive tools | — |
| Kvass wort `plants:kvass_wort` | Kvass wort ×2; by-product: Waterskin ×1 | Flatbread ×2, Waterskin with water ×1 | — | hands | — | 4 s | Cook 1 | 6 | 3. Pottery and early metalworking | — |
| Turnip in brine `plants:brined_turnip` | Turnip in brine ×3 | Turnip ×3, Salt ×1 | — | hands | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Carrot in brine `plants:brined_carrot` | Carrot in brine ×3 | Carrot ×3, Salt ×1 | — | hands | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Apple juice `plants:apple_juice` | Apple juice ×2 | Apple ×4 | — | hands | — | 4 s | Cook 4 | 1 | 0. Survival without tools | — |
| Pickled mushrooms `plants:pickled_mushrooms` | Pickled mushrooms ×4 | Mushroom ×4, Vinegar ×1 | — | hands | — | 4 s | Cook 4 | 6 | 1. Primitive tools | Pickled honey fungus `plants:pickled_mushrooms_from_honey_fungus`, Pickled chanterelles `plants:pickled_mushrooms_from_chanterelle` |
| Pickled honey fungus `plants:pickled_mushrooms_from_honey_fungus` | Pickled mushrooms ×4 | Honey fungus ×4, Vinegar ×1 | — | hands | — | 4 s | Cook 4 | 6 | 1. Primitive tools | Pickled mushrooms `plants:pickled_mushrooms`, Pickled chanterelles `plants:pickled_mushrooms_from_chanterelle` |
| Pickled chanterelles `plants:pickled_mushrooms_from_chanterelle` | Pickled mushrooms ×4 | Chanterelles ×4, Vinegar ×1 | — | hands | — | 4 s | Cook 4 | 6 | 1. Primitive tools | Pickled mushrooms `plants:pickled_mushrooms`, Pickled honey fungus `plants:pickled_mushrooms_from_honey_fungus` |
| Dried thyme `plants:dried_thyme` | Dried thyme ×1 | Thyme sprigs ×3 | — | Drying rack | — | 6 s | Herbalism 1 | 4 | 2. Wood, bone and leather | — |
| Dried mint `plants:dried_mint` | Dried mint ×1 | Mint sprigs ×3 | — | Drying rack | — | 6 s | Herbalism 1 | 4 | 2. Wood, bone and leather | — |
| Dried fireweed `plants:dried_fireweed` | Dried fireweed ×1 | Fireweed leaves ×3 | — | Drying rack | — | 6 s | Herbalism 1 | 4 | 2. Wood, bone and leather | — |
| Meat in vinegar `plants:salted_meat_from_raw_meat` | Salted meat ×2 | Raw meat ×2, Vinegar ×1 | — | hands | — | 4 s | Cook 3 | 6 | 1. Primitive tools | Salted meat `animals:salted_meat` |
| Fish in vinegar `plants:salted_fish_from_roach` | Salted fish ×2 | Roach ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Fish in vinegar `plants:salted_fish_from_pike` | Salted fish ×2 | Pike ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Fish in vinegar `plants:salted_fish_from_salmon` | Salted fish ×2 | Salmon ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Fish in vinegar `plants:salted_fish_from_cod` | Salted fish ×2 | Cod ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Fish in vinegar `plants:salted_fish_from_parrotfish` | Salted fish ×2 | Parrotfish ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_catfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Fish in vinegar `plants:salted_fish_from_catfish` | Salted fish ×2 | Catfish ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_perch` |
| Fish in vinegar `plants:salted_fish_from_perch` | Salted fish ×2 | Perch ×2, Vinegar ×1 | — | hands | — | 3 s | Cook 3 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish_from_roach`, Salted fish `animals:salted_fish_from_pike`, Salted fish `animals:salted_fish_from_salmon`, Salted fish `animals:salted_fish_from_cod`, Salted fish `animals:salted_fish_from_parrotfish`, Salted fish `animals:salted_fish_from_catfish`, Salted fish `animals:salted_fish_from_perch`, Fish in vinegar `plants:salted_fish_from_roach`, Fish in vinegar `plants:salted_fish_from_pike`, Fish in vinegar `plants:salted_fish_from_salmon`, Fish in vinegar `plants:salted_fish_from_cod`, Fish in vinegar `plants:salted_fish_from_parrotfish`, Fish in vinegar `plants:salted_fish_from_catfish` |
| Honey and wax `plants:honey_from_honeycomb` | Honey ×2; by-product: Beeswax ×1 | Honeycomb ×1 | — | hands | — | 3 s | Cook 1 | 6 | 1. Primitive tools | — |
| Mead wort `plants:mead_wort` | Mead wort ×2; by-product: Waterskin ×1 | Honey ×2, Waterskin with water ×1 | — | hands | — | 3 s | Cook 5 | 7 | 2. Wood, bone and leather | — |
| Dried blueberries `plants:dried_berries_from_blueberry` | Dried berries ×1 | Blueberry ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried raspberries `plants:dried_berries_from_raspberry`, Dried currants `plants:dried_berries_from_currant`, Dried cranberries `plants:dried_berries_from_cranberry`, Dried cherries `plants:dried_berries_from_cherry`, Dried rowan berries `plants:dried_berries_from_rowan`, Dried rosehips `plants:dried_berries_from_rosehip` |
| Dried raspberries `plants:dried_berries_from_raspberry` | Dried berries ×1 | Raspberry ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried blueberries `plants:dried_berries_from_blueberry`, Dried currants `plants:dried_berries_from_currant`, Dried cranberries `plants:dried_berries_from_cranberry`, Dried cherries `plants:dried_berries_from_cherry`, Dried rowan berries `plants:dried_berries_from_rowan`, Dried rosehips `plants:dried_berries_from_rosehip` |
| Dried currants `plants:dried_berries_from_currant` | Dried berries ×1 | Currant ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried blueberries `plants:dried_berries_from_blueberry`, Dried raspberries `plants:dried_berries_from_raspberry`, Dried cranberries `plants:dried_berries_from_cranberry`, Dried cherries `plants:dried_berries_from_cherry`, Dried rowan berries `plants:dried_berries_from_rowan`, Dried rosehips `plants:dried_berries_from_rosehip` |
| Dried cranberries `plants:dried_berries_from_cranberry` | Dried berries ×1 | Cranberry ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried blueberries `plants:dried_berries_from_blueberry`, Dried raspberries `plants:dried_berries_from_raspberry`, Dried currants `plants:dried_berries_from_currant`, Dried cherries `plants:dried_berries_from_cherry`, Dried rowan berries `plants:dried_berries_from_rowan`, Dried rosehips `plants:dried_berries_from_rosehip` |
| Dried cherries `plants:dried_berries_from_cherry` | Dried berries ×1 | Cherries ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried blueberries `plants:dried_berries_from_blueberry`, Dried raspberries `plants:dried_berries_from_raspberry`, Dried currants `plants:dried_berries_from_currant`, Dried cranberries `plants:dried_berries_from_cranberry`, Dried rowan berries `plants:dried_berries_from_rowan`, Dried rosehips `plants:dried_berries_from_rosehip` |
| Dried rowan berries `plants:dried_berries_from_rowan` | Dried berries ×1 | Rowan ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried blueberries `plants:dried_berries_from_blueberry`, Dried raspberries `plants:dried_berries_from_raspberry`, Dried currants `plants:dried_berries_from_currant`, Dried cranberries `plants:dried_berries_from_cranberry`, Dried cherries `plants:dried_berries_from_cherry`, Dried rosehips `plants:dried_berries_from_rosehip` |
| Dried rosehips `plants:dried_berries_from_rosehip` | Dried berries ×1 | Rose hip ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried blueberries `plants:dried_berries_from_blueberry`, Dried raspberries `plants:dried_berries_from_raspberry`, Dried currants `plants:dried_berries_from_currant`, Dried cranberries `plants:dried_berries_from_cranberry`, Dried cherries `plants:dried_berries_from_cherry`, Dried rowan berries `plants:dried_berries_from_rowan` |
| Dried mushrooms `plants:dried_mushrooms` | Dried mushrooms ×1 | Mushroom ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried morels `plants:dried_mushrooms_from_morel`, Dried honey fungus `plants:dried_mushrooms_from_honey_fungus`, Dried porcini `plants:dried_mushrooms_from_porcini`, Dried chanterelles `plants:dried_mushrooms_from_chanterelle` |
| Dried morels `plants:dried_mushrooms_from_morel` | Dried mushrooms ×1 | Morels ×2 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried mushrooms `plants:dried_mushrooms`, Dried honey fungus `plants:dried_mushrooms_from_honey_fungus`, Dried porcini `plants:dried_mushrooms_from_porcini`, Dried chanterelles `plants:dried_mushrooms_from_chanterelle` |
| Dried honey fungus `plants:dried_mushrooms_from_honey_fungus` | Dried mushrooms ×1 | Honey fungus ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried mushrooms `plants:dried_mushrooms`, Dried morels `plants:dried_mushrooms_from_morel`, Dried porcini `plants:dried_mushrooms_from_porcini`, Dried chanterelles `plants:dried_mushrooms_from_chanterelle` |
| Dried porcini `plants:dried_mushrooms_from_porcini` | Dried mushrooms ×1 | Porcini ×2 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried mushrooms `plants:dried_mushrooms`, Dried morels `plants:dried_mushrooms_from_morel`, Dried honey fungus `plants:dried_mushrooms_from_honey_fungus`, Dried chanterelles `plants:dried_mushrooms_from_chanterelle` |
| Dried chanterelles `plants:dried_mushrooms_from_chanterelle` | Dried mushrooms ×1 | Chanterelles ×3 | — | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | Dried mushrooms `plants:dried_mushrooms`, Dried morels `plants:dried_mushrooms_from_morel`, Dried honey fungus `plants:dried_mushrooms_from_honey_fungus`, Dried porcini `plants:dried_mushrooms_from_porcini` |
| Apple pastila `plants:pastila` | Pastila ×2 | Apple ×3 | — | Drying rack | — | 10 s | Craftsmanship 2 | 4 | 2. Wood, bone and leather | Cranberry pastila `plants:pastila_from_cranberry`, Rowan pastila `plants:pastila_from_rowan` |
| Cranberry pastila `plants:pastila_from_cranberry` | Pastila ×2 | Apple ×2, Cranberry ×4 | — | Drying rack | — | 10 s | Craftsmanship 2 | 4 | 2. Wood, bone and leather | Apple pastila `plants:pastila`, Rowan pastila `plants:pastila_from_rowan` |
| Rowan pastila `plants:pastila_from_rowan` | Pastila ×2 | Apple ×2, Rowan ×4 | — | Drying rack | — | 10 s | Craftsmanship 2 | 4 | 2. Wood, bone and leather | Apple pastila `plants:pastila`, Cranberry pastila `plants:pastila_from_cranberry` |

## Smelting and firing (`smelt`)

| Recipe | Makes | Uses up | In the bag | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|---|
| Copper ingot `tools:copper_bar` | Copper ingot ×1 | Copper ore ×2, Charcoal ×1 | — | Forge | — | 6 s | — | 6 | 3. Pottery and early metalworking | — |
| Glass `materials:glass` | Glass ×1 | Sand ×2, Charcoal ×1 | — | Forge | — | 6 s | Smithing 1 | 6 | 3. Pottery and early metalworking | — |
| Bloom `materials:iron_bloom` | Bloom ×1 | Iron ore ×2, Charcoal ×1 | — | Bloomery | — | 10 s | Smithing 6 | 11 | 5. Iron | — |
| Iron ingot `materials:iron_bar` | Iron ingot ×2 | Bloom ×1, Charcoal ×1 | — | Forge | — | 6 s | Smithing 7 | 12 | 5. Iron | — |
| Tin ingot `materials:tin_bar` | Tin ingot ×1 | Tin ore ×2, Charcoal ×1 | — | Forge | — | 6 s | Smithing 1 | 8 | 3. Pottery and early metalworking | — |
| Gold ingot `materials:gold_bar` | Gold ingot ×1 | Gold ore ×2, Charcoal ×1 | — | Forge | — | 8 s | Smithing 2 | 11 | 4. Bronze | — |
| Platinum ingot `materials:platinum_bar` | Platinum ingot ×1 | Platinum ore ×3, Charcoal ×2 | — | Forge | — | 12 s | Smithing 4 | 11 | 4. Bronze | — |
| Silver ingot `materials:silver_bar` | Silver ingot ×1 | Silver ore ×2, Charcoal ×1 | — | Forge | — | 7 s | Smithing 2 | 11 | 4. Bronze | — |
| Brick `tools:brick` | Brick ×1 | Clay ×1 | — | Kiln | — | 4 s | Craftsmanship 2 | 4 | 3. Pottery and early metalworking | — |
| Charcoal `tools:charcoal` | Charcoal ×2 | Log ×1 | — | Kiln | — | 6 s | Chopping 3 | 4 | 3. Pottery and early metalworking | — |
| Clay pot `tools:pot` | Clay pot ×1 | Raw pot ×1 | — | Kiln | — | 6 s | Craftsmanship 2 | 7 | 3. Pottery and early metalworking | — |
| Crucible `materials:crucible` | Crucible ×1 | Raw crucible ×1 | — | Kiln | — | 8 s | Craftsmanship 2 | 7 | 3. Pottery and early metalworking | — |
| Bronze ingot `materials:bronze_bar` | Bronze ingot ×3 | Copper ingot ×3, Tin ingot ×1, Charcoal ×1 | Crucible ×1 | Forge | — | 8 s | Smithing 5 | 9 | 3. Pottery and early metalworking | — |
| Steel ingot `materials:steel_bar` | Steel ingot ×1 | Iron ingot ×1, Charcoal ×1 | Crucible ×1 | Bloomery | — | 12 s | Smithing 9 | 13 | 5. Iron | — |
| Tar `materials:tar` | Tar ×1; by-product: Charcoal ×1 (50%) | Log ×2 | Clay pot ×1 | Kiln | — | 8 s | Chopping 3 | 8 | 3. Pottery and early metalworking | — |
| Oil lamp `tools:oil_lamp_empty` | Empty oil lamp ×1 | Raw oil lamp ×1 | — | Kiln | — | 5 s | Craftsmanship 2 | 7 | 3. Pottery and early metalworking | — |
| Jug `tools:table_jug` | Jug ×1 | Raw pot ×2 | — | Kiln | — | 6 s | Craftsmanship 3 | 7 | 3. Pottery and early metalworking | — |
| Mugs `tools:table_cups` | Mugs ×1 | Raw pot ×1 | — | Kiln | — | 6 s | Craftsmanship 3 | 7 | 3. Pottery and early metalworking | — |
| Roof tiles `materials:roof_tiles` | Roof tiles ×1 | Clay ×1 | — | Kiln | — | 4 s | Building 2 | 4 | 3. Pottery and early metalworking | — |
| Green roof tiles `materials:roof_green` | Green roof tiles ×4 | Roof tiles ×4, Green dye ×1 | — | Kiln | — | 6 s | Building 2 | 9 | 3. Pottery and early metalworking | — |

## Cooking (`cook`)

| Recipe | Makes | Uses up | In the bag | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|---|
| Roast mushrooms `plants:fried_mushrooms` | Roast mushrooms ×1 | Mushroom ×4 | — | Campfire (or Fireplace) | — | 4 s | — | 1 | 0. Survival without tools | Roast honey fungus `plants:fried_mushrooms_from_honey_fungus`, Roast porcini `plants:fried_mushrooms_from_porcini`, Roast chanterelles `plants:fried_mushrooms_from_chanterelle` |
| Roast honey fungus `plants:fried_mushrooms_from_honey_fungus` | Roast mushrooms ×1 | Honey fungus ×4 | — | Campfire (or Fireplace) | — | 4 s | — | 1 | 0. Survival without tools | Roast mushrooms `plants:fried_mushrooms`, Roast porcini `plants:fried_mushrooms_from_porcini`, Roast chanterelles `plants:fried_mushrooms_from_chanterelle` |
| Roast porcini `plants:fried_mushrooms_from_porcini` | Roast mushrooms ×1 | Porcini ×2 | — | Campfire (or Fireplace) | — | 4 s | — | 1 | 0. Survival without tools | Roast mushrooms `plants:fried_mushrooms`, Roast honey fungus `plants:fried_mushrooms_from_honey_fungus`, Roast chanterelles `plants:fried_mushrooms_from_chanterelle` |
| Roast chanterelles `plants:fried_mushrooms_from_chanterelle` | Roast mushrooms ×1 | Chanterelles ×4 | — | Campfire (or Fireplace) | — | 4 s | — | 1 | 0. Survival without tools | Roast mushrooms `plants:fried_mushrooms`, Roast honey fungus `plants:fried_mushrooms_from_honey_fungus`, Roast porcini `plants:fried_mushrooms_from_porcini` |
| Roast fish `animals:roasted_fish_from_roach` | Roast fish ×1 | Roach ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_pike`, Roast fish `animals:roasted_fish_from_salmon`, Roast fish `animals:roasted_fish_from_cod`, Roast fish `animals:roasted_fish_from_parrotfish`, Roast fish `animals:roasted_fish_from_catfish`, Roast fish `animals:roasted_fish_from_perch` |
| Roast fish `animals:roasted_fish_from_pike` | Roast fish ×1 | Pike ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_roach`, Roast fish `animals:roasted_fish_from_salmon`, Roast fish `animals:roasted_fish_from_cod`, Roast fish `animals:roasted_fish_from_parrotfish`, Roast fish `animals:roasted_fish_from_catfish`, Roast fish `animals:roasted_fish_from_perch` |
| Roast fish `animals:roasted_fish_from_salmon` | Roast fish ×1 | Salmon ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_roach`, Roast fish `animals:roasted_fish_from_pike`, Roast fish `animals:roasted_fish_from_cod`, Roast fish `animals:roasted_fish_from_parrotfish`, Roast fish `animals:roasted_fish_from_catfish`, Roast fish `animals:roasted_fish_from_perch` |
| Roast fish `animals:roasted_fish_from_cod` | Roast fish ×1 | Cod ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_roach`, Roast fish `animals:roasted_fish_from_pike`, Roast fish `animals:roasted_fish_from_salmon`, Roast fish `animals:roasted_fish_from_parrotfish`, Roast fish `animals:roasted_fish_from_catfish`, Roast fish `animals:roasted_fish_from_perch` |
| Roast fish `animals:roasted_fish_from_parrotfish` | Roast fish ×1 | Parrotfish ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_roach`, Roast fish `animals:roasted_fish_from_pike`, Roast fish `animals:roasted_fish_from_salmon`, Roast fish `animals:roasted_fish_from_cod`, Roast fish `animals:roasted_fish_from_catfish`, Roast fish `animals:roasted_fish_from_perch` |
| Roast fish `animals:roasted_fish_from_catfish` | Roast fish ×1 | Catfish ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_roach`, Roast fish `animals:roasted_fish_from_pike`, Roast fish `animals:roasted_fish_from_salmon`, Roast fish `animals:roasted_fish_from_cod`, Roast fish `animals:roasted_fish_from_parrotfish`, Roast fish `animals:roasted_fish_from_perch` |
| Roast fish `animals:roasted_fish_from_perch` | Roast fish ×1 | Perch ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | Roast fish `animals:roasted_fish_from_roach`, Roast fish `animals:roasted_fish_from_pike`, Roast fish `animals:roasted_fish_from_salmon`, Roast fish `animals:roasted_fish_from_cod`, Roast fish `animals:roasted_fish_from_parrotfish`, Roast fish `animals:roasted_fish_from_catfish` |
| Roast meat `animals:roasted_meat` | Roast meat ×1 | Raw meat ×1, Branch ×1 | — | Campfire (or Fireplace) | — | 4 s | — | 2 | 0. Survival without tools | — |
| Smoked meat `animals:smoked_meat` | Smoked meat ×2 | Raw meat ×2 | — | Smokehouse | — | 20 s | Cook 3 | 6 | 1. Primitive tools | — |
| Smoked fish `animals:smoked_fish_from_roach` | Smoked fish ×2 | Roach ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_pike`, Smoked fish `animals:smoked_fish_from_salmon`, Smoked fish `animals:smoked_fish_from_cod`, Smoked fish `animals:smoked_fish_from_parrotfish`, Smoked fish `animals:smoked_fish_from_catfish`, Smoked fish `animals:smoked_fish_from_perch` |
| Smoked fish `animals:smoked_fish_from_pike` | Smoked fish ×2 | Pike ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_roach`, Smoked fish `animals:smoked_fish_from_salmon`, Smoked fish `animals:smoked_fish_from_cod`, Smoked fish `animals:smoked_fish_from_parrotfish`, Smoked fish `animals:smoked_fish_from_catfish`, Smoked fish `animals:smoked_fish_from_perch` |
| Smoked fish `animals:smoked_fish_from_salmon` | Smoked fish ×2 | Salmon ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_roach`, Smoked fish `animals:smoked_fish_from_pike`, Smoked fish `animals:smoked_fish_from_cod`, Smoked fish `animals:smoked_fish_from_parrotfish`, Smoked fish `animals:smoked_fish_from_catfish`, Smoked fish `animals:smoked_fish_from_perch` |
| Smoked fish `animals:smoked_fish_from_cod` | Smoked fish ×2 | Cod ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_roach`, Smoked fish `animals:smoked_fish_from_pike`, Smoked fish `animals:smoked_fish_from_salmon`, Smoked fish `animals:smoked_fish_from_parrotfish`, Smoked fish `animals:smoked_fish_from_catfish`, Smoked fish `animals:smoked_fish_from_perch` |
| Smoked fish `animals:smoked_fish_from_parrotfish` | Smoked fish ×2 | Parrotfish ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_roach`, Smoked fish `animals:smoked_fish_from_pike`, Smoked fish `animals:smoked_fish_from_salmon`, Smoked fish `animals:smoked_fish_from_cod`, Smoked fish `animals:smoked_fish_from_catfish`, Smoked fish `animals:smoked_fish_from_perch` |
| Smoked fish `animals:smoked_fish_from_catfish` | Smoked fish ×2 | Catfish ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_roach`, Smoked fish `animals:smoked_fish_from_pike`, Smoked fish `animals:smoked_fish_from_salmon`, Smoked fish `animals:smoked_fish_from_cod`, Smoked fish `animals:smoked_fish_from_parrotfish`, Smoked fish `animals:smoked_fish_from_perch` |
| Smoked fish `animals:smoked_fish_from_perch` | Smoked fish ×2 | Perch ×2 | — | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | Smoked fish `animals:smoked_fish_from_roach`, Smoked fish `animals:smoked_fish_from_pike`, Smoked fish `animals:smoked_fish_from_salmon`, Smoked fish `animals:smoked_fish_from_cod`, Smoked fish `animals:smoked_fish_from_parrotfish`, Smoked fish `animals:smoked_fish_from_catfish` |
| Baked pumpkin `plants:baked_pumpkin` | Baked pumpkin ×3 | Pumpkin ×1 | — | Campfire (or Fireplace) | — | 5 s | Cook 1 | 1 | 0. Survival without tools | — |
| Bone glue `materials:bone_glue` | Bone glue ×1 | Bone ×3, Branch ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | Sundew glue `plants:bone_glue_from_sundew` |
| Nettle salve `plants:nettle_salve` | Nettle salve ×1 | Nettle leaves ×4, Fat ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Herbalism 6 | 8 | 3. Pottery and early metalworking | — |
| Roasted acorns `plants:roasted_acorns` | Roasted acorns ×1 | Acorn ×6 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Sundew glue `plants:bone_glue_from_sundew` | Bone glue ×1 | Sundew leaves ×6, Branch ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | Bone glue `materials:bone_glue` |
| Flatbread `plants:flatbread` | Flatbread ×1 | Flour ×2 | — | Kiln | — | 5 s | Cook 4 | 4 | 3. Pottery and early metalworking | — |
| Primrose tea `plants:primrose_tea` | Primrose tea ×1 | Evening primrose flowers ×4 | Clay pot ×1 | Campfire (or Fireplace) | — | 3 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Roasted seeds `plants:roasted_seeds` | Roasted seeds ×1 | Sunflower seeds ×8 | — | Campfire (or Fireplace) | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Boil sea water `tools:waterskin_full_from_waterskin_sea` | Waterskin with water ×1 | Waterskin with sea water ×1 | — | Campfire (or Fireplace) | — | 6 s | — | 6 | 2. Wood, bone and leather | Boil sea water in a pot `tools:waterskin_full_from_pot` |
| Baked clams `animals:baked_clams_from_clam` | Baked shellfish ×1 | Clam ×3, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 1 | 0. Survival without tools | Baked mussels `animals:baked_clams_from_mussel` |
| Baked mussels `animals:baked_clams_from_mussel` | Baked shellfish ×1; by-product: Pearl ×1 (12%) | Pearl mussel ×3, Branch ×1 | — | Campfire (or Fireplace) | — | 3 s | — | 1 | 0. Survival without tools | Baked clams `animals:baked_clams_from_clam` |
| Clam chowder `animals:clam_chowder_from_clam` | Clam chowder ×2; by-product: Waterskin ×1 | Clam ×4, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Mussel chowder `animals:clam_chowder_from_mussel` |
| Mussel chowder `animals:clam_chowder_from_mussel` | Clam chowder ×2; by-product: Waterskin ×1; by-product: Pearl ×1 (15%) | Pearl mussel ×4, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Clam chowder `animals:clam_chowder_from_clam` |
| Meat stew `animals:meat_stew` | Meat stew ×2; by-product: Waterskin ×1 | Raw meat ×2, Turnip ×1, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Fish soup `animals:fish_soup_from_roach` | Fish soup ×2; by-product: Waterskin ×1 | Roach ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_pike`, Fish soup `animals:fish_soup_from_salmon`, Fish soup `animals:fish_soup_from_cod`, Fish soup `animals:fish_soup_from_parrotfish`, Fish soup `animals:fish_soup_from_catfish`, Fish soup `animals:fish_soup_from_perch` |
| Fish soup `animals:fish_soup_from_pike` | Fish soup ×2; by-product: Waterskin ×1 | Pike ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_roach`, Fish soup `animals:fish_soup_from_salmon`, Fish soup `animals:fish_soup_from_cod`, Fish soup `animals:fish_soup_from_parrotfish`, Fish soup `animals:fish_soup_from_catfish`, Fish soup `animals:fish_soup_from_perch` |
| Fish soup `animals:fish_soup_from_salmon` | Fish soup ×2; by-product: Waterskin ×1 | Salmon ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_roach`, Fish soup `animals:fish_soup_from_pike`, Fish soup `animals:fish_soup_from_cod`, Fish soup `animals:fish_soup_from_parrotfish`, Fish soup `animals:fish_soup_from_catfish`, Fish soup `animals:fish_soup_from_perch` |
| Fish soup `animals:fish_soup_from_cod` | Fish soup ×2; by-product: Waterskin ×1 | Cod ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_roach`, Fish soup `animals:fish_soup_from_pike`, Fish soup `animals:fish_soup_from_salmon`, Fish soup `animals:fish_soup_from_parrotfish`, Fish soup `animals:fish_soup_from_catfish`, Fish soup `animals:fish_soup_from_perch` |
| Fish soup `animals:fish_soup_from_parrotfish` | Fish soup ×2; by-product: Waterskin ×1 | Parrotfish ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_roach`, Fish soup `animals:fish_soup_from_pike`, Fish soup `animals:fish_soup_from_salmon`, Fish soup `animals:fish_soup_from_cod`, Fish soup `animals:fish_soup_from_catfish`, Fish soup `animals:fish_soup_from_perch` |
| Fish soup `animals:fish_soup_from_catfish` | Fish soup ×2; by-product: Waterskin ×1 | Catfish ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_roach`, Fish soup `animals:fish_soup_from_pike`, Fish soup `animals:fish_soup_from_salmon`, Fish soup `animals:fish_soup_from_cod`, Fish soup `animals:fish_soup_from_parrotfish`, Fish soup `animals:fish_soup_from_perch` |
| Fish soup `animals:fish_soup_from_perch` | Fish soup ×2; by-product: Waterskin ×1 | Perch ×2, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Fish soup `animals:fish_soup_from_roach`, Fish soup `animals:fish_soup_from_pike`, Fish soup `animals:fish_soup_from_salmon`, Fish soup `animals:fish_soup_from_cod`, Fish soup `animals:fish_soup_from_parrotfish`, Fish soup `animals:fish_soup_from_catfish` |
| Black dye `plants:dye_black` | Black dye ×2; by-product: Waterskin ×1 | Charcoal ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Yellow dye `plants:dye_yellow` | Yellow dye ×2; by-product: Waterskin ×1 | Evening primrose flowers ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Pink dye `plants:dye_pink` | Pink dye ×2; by-product: Waterskin ×1 | Cranberry ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | Pink dye of raspberries `plants:dye_pink_from_raspberry` |
| Pink dye of raspberries `plants:dye_pink_from_raspberry` | Pink dye ×2; by-product: Waterskin ×1 | Raspberry ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | Pink dye `plants:dye_pink` |
| Violet dye `plants:dye_violet` | Violet dye ×2; by-product: Waterskin ×1 | Blueberry ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Brown dye `plants:dye_brown` | Brown dye ×2; by-product: Waterskin ×1 | Acorn ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| White dye `plants:dye_white` | White dye ×2; by-product: Waterskin ×1 | Chalk ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Grey dye `plants:dye_grey` | Grey dye ×2; by-product: Waterskin ×1 | Ash ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Green dye `plants:dye_green` | Green dye ×2; by-product: Waterskin ×1 | Nettle leaves ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Ochre dye `plants:dye_ochre` | Ochre dye ×2; by-product: Waterskin ×1 | Ochre ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Red dye `plants:dye_red` | Red dye ×2; by-product: Waterskin ×1 | Madder root ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Blue dye `plants:dye_blue` | Blue dye ×2; by-product: Waterskin ×1 | Woad leaves ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Purple dye `plants:dye_purple` | Purple dye ×2; by-product: Waterskin ×1 | Murex snail ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Beer wort `plants:beer_wort` | Beer wort ×2; by-product: Waterskin ×1 | Seed ×8, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Cook 4 | 8 | 3. Pottery and early metalworking | — |
| Thyme tea `plants:thyme_tea` | Thyme tea ×2; by-product: Waterskin ×1 | Dried thyme ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Mint tea `plants:mint_tea` | Mint tea ×2; by-product: Waterskin ×1 | Dried mint ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Fireweed tea `plants:fireweed_tea` | Fireweed tea ×2; by-product: Waterskin ×1 | Dried fireweed ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Herbal blend `plants:herbal_blend` | Herbal blend ×2; by-product: Waterskin ×1 | Dried thyme ×1, Dried mint ×1, Dried fireweed ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Herbalism 8 | 8 | 3. Pottery and early metalworking | — |
| Healing balm `plants:healing_balm` | Healing balm ×1 | Nettle salve ×1, Dried thyme ×2, Moss ×2 | Clay pot ×1 | Campfire (or Fireplace) | — | 8 s | Herbalism 10 | 9 | 3. Pottery and early metalworking | — |
| Rosehip tea `plants:rosehip_tea` | Rosehip tea ×2; by-product: Waterskin ×1 | Rose hip ×6, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Herbalism 3 | 8 | 3. Pottery and early metalworking | — |
| Blueberry jam `plants:blueberry_jam` | Blueberry jam ×1 | Blueberry ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Raspberry jam `plants:raspberry_jam` | Raspberry jam ×1 | Raspberry ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Currant jam `plants:currant_jam` | Currant jam ×1 | Currant ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Cranberry jam `plants:cranberry_jam` | Cranberry jam ×1 | Cranberry ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Rose hip jam `plants:rosehip_jam` | Rose hip jam ×1 | Rose hip ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Rowan jam `plants:rowan_jam` | Rowan jam ×1 | Rowan ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Cherry jam `plants:cherry_jam` | Cherry jam ×1 | Cherries ×3, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Apple jam `plants:apple_jam` | Apple jam ×1 | Apple ×2, Honey ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Honey gingerbread `plants:honey_gingerbread` | Honey gingerbread ×2 | Flour ×2, Honey ×1 | — | Kiln | — | 6 s | Cook 6 | 7 | 3. Pottery and early metalworking | — |
| Vegetable stew `plants:vegetable_stew` | Vegetable stew ×2; by-product: Waterskin ×1 | Turnip ×1, Carrot ×1, Peas ×3, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Mushroom stew `plants:mushroom_stew` | Mushroom stew ×2; by-product: Waterskin ×1 | Mushroom ×4, Turnip ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Porcini stew `plants:mushroom_stew_from_porcini`, Honey fungus stew `plants:mushroom_stew_from_honey_fungus`, Chanterelle stew `plants:mushroom_stew_from_chanterelle` |
| Porcini stew `plants:mushroom_stew_from_porcini` | Mushroom stew ×2; by-product: Waterskin ×1 | Porcini ×2, Turnip ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Mushroom stew `plants:mushroom_stew`, Honey fungus stew `plants:mushroom_stew_from_honey_fungus`, Chanterelle stew `plants:mushroom_stew_from_chanterelle` |
| Honey fungus stew `plants:mushroom_stew_from_honey_fungus` | Mushroom stew ×2; by-product: Waterskin ×1 | Honey fungus ×4, Turnip ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Mushroom stew `plants:mushroom_stew`, Porcini stew `plants:mushroom_stew_from_porcini`, Chanterelle stew `plants:mushroom_stew_from_chanterelle` |
| Chanterelle stew `plants:mushroom_stew_from_chanterelle` | Mushroom stew ×2; by-product: Waterskin ×1 | Chanterelles ×4, Turnip ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Mushroom stew `plants:mushroom_stew`, Porcini stew `plants:mushroom_stew_from_porcini`, Honey fungus stew `plants:mushroom_stew_from_honey_fungus` |
| Boil sea water in a pot `tools:waterskin_full_from_pot` | Waterskin with water ×1; by-product: Salt ×1 (50%) | Waterskin with sea water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Cook 2 | 8 | 3. Pottery and early metalworking | Boil sea water `tools:waterskin_full_from_waterskin_sea` |
| Boiled crayfish `tools:boiled_crayfish` | Boiled crayfish ×5; by-product: Waterskin ×1 | Crayfish ×5, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 5 s | Cook 1 | 8 | 3. Pottery and early metalworking | — |
| Crayfish soup `tools:crayfish_soup` | Crayfish soup ×2; by-product: Waterskin ×1 | Crayfish ×5, Carrot ×1, Waterskin with water ×1 | Clay pot ×1 | Campfire (or Fireplace) | — | 6 s | Cook 3 | 8 | 3. Pottery and early metalworking | — |
