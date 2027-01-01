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
| Crafting (`craft`) | 429 | hands, Campfire, Workbench, Anvil, Loom, Potter's wheel |
| Refining (`refine`) | 81 | hands, Workbench, Drying rack, Compost bin, Loom, Campfire, Spinning wheel, Hand quern, Churn |
| Smelting and firing (`smelt`) | 23 | Forge, Bloomery, Kiln |
| Cooking (`cook`) | 90 | Campfire, Smokehouse, Kiln |

## Crafting (`craft`)

| Recipe | Makes | Uses up | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|
| Dry bouquet `biomes:dry_bouquet` | Dry bouquet ×1 | Feather grass ×6 | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Coral beads `materials:coral_beads` | Coral beads ×1 | Piece of coral ×6, Cord ×1 | hands | knife | 6 s | Craftsmanship 4 | 3 | 1. Primitive tools | — |
| Coral pendant `materials:coral_pendant` | Coral pendant ×1 | Piece of coral ×2, Cord ×1 | hands | knife | 4 s | Craftsmanship 2 | 3 | 1. Primitive tools | — |
| Coral on a stand `materials:table_coral` | Coral on a stand ×1 | Piece of coral ×3, Planks ×1 | hands | knife | 4 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Bandage `plants:bandage` | Bandage ×1 | Moss ×2, Fiber ×2 | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Poultice `plants:poultice` | Poultice ×1 | Moss ×3, Bandage ×1 | Campfire (or Fireplace) | — | 4 s | Herbalism 1 | 2 | 0. Survival without tools | — |
| Snowball `resources:snowball` | Snowball ×2 | Snow ×1 | hands | — | 1 s | — | 1 | 0. Survival without tools | — |
| Campfire `resources:campfire` | Campfire ×1 | Branch ×5, Fiber ×5 | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Feeder `animals:feeder` | Feeder ×1 | Planks ×3, Branch ×2 | hands | axe | 8 s | Building 1 | 5 | 1. Primitive tools | — |
| Waterer `animals:waterer` | Waterer ×1 | Log ×1 | hands | axe (wear 2) | 10 s | Building 1 | 4 | 1. Primitive tools | — |
| Haystack `animals:haystack` | Haystack ×1 | Branch ×8, Cord ×1 | hands | axe | 8 s | Building 1 | 4 | 1. Primitive tools | — |
| Wattle `materials:wattle` | Wattle ×1 | Branch ×4 | hands | — | 3 s | — | 1 | 0. Survival without tools | — |
| Snowman `plants:snowman` | Snowman ×1 | Snow ×6, Branch ×2, Charcoal ×1, Carrot ×1 | hands | — | 6 s | Craftsmanship 2 | 5 | 3. Pottery and early metalworking | — |
| Kapok `plants:kapok` | Kapok ×3 | Ceiba pod ×1 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Spruce wreath `plants:spruce_wreath` | Spruce wreath ×1 | Branch ×4, Cone ×2, Cord ×1, Rowan (any) ×3 | hands | — | 5 s | Forage 1 | 2 | 1. Primitive tools | — |
| Spruce garland `plants:spruce_garland` | Spruce garland ×1 | Branch ×6, Cone ×3, Cord ×2, Rowan (any) ×4 | hands | — | 8 s | Forage 2 | 2 | 1. Primitive tools | — |
| Big snare `tools:big_snare` | Big snare ×1 | Branch ×4, Cord ×5 | hands | — | 5 s | Hunt 3 | 2 | 1. Primitive tools | — |
| Boundary post `tools:boundary_post` | Boundary post ×1 | Log ×1, Branch ×2, Cord ×2 | hands | — | 6 s | — | 4 | 1. Primitive tools | — |
| Carved pole `tools:carved_pole` | Carved pole ×1 | Log ×6 | hands | axe, knife | 20 s | Chopping 9 | 4 | 1. Primitive tools | — |
| Fence `tools:fence` | Fence ×2 | Branch ×3, Cord ×1 | hands | — | 3 s | — | 2 | 1. Primitive tools | — |
| Wicket `tools:wicket` | Wicket ×1 | Branch ×4, Cord ×1 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Gate `tools:gate` | Gate ×1 | Branch ×8, Cord ×2 | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Woven hat `tools:fiber_hat` | Woven hat ×1 | Fiber ×4 | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Straw hat `tools:straw_hat` | Straw hat ×1 | Fiber ×8, Cord ×1 | hands | — | 6 s | Craftsmanship 2 | 2 | 1. Primitive tools | — |
| Grass cape `tools:grass_cape` | Grass cape ×1 | Fiber ×8, Cord ×2 | hands | — | 8 s | Forage 2 | 2 | 1. Primitive tools | — |
| Leg wraps `tools:leg_wraps` | Leg wraps ×1 | Fiber ×5, Cord ×1 | hands | — | 5 s | — | 2 | 1. Primitive tools | — |
| Bast shoes `tools:bast_shoes` | Bast shoes ×1 | Fiber ×4, Cord ×2 | hands | — | 5 s | Forage 2 | 2 | 1. Primitive tools | — |
| Fiber tunic `tools:fiber_tunic` | Fiber tunic ×1 | Fiber ×10, Cord ×1 | hands | — | 8 s | — | 2 | 1. Primitive tools | — |
| Fish trap `tools:fish_trap` | Fish trap ×1 | Branch ×8, Cord ×2 | hands | — | 8 s | Fishing 2 | 2 | 1. Primitive tools | — |
| Fishing rod `tools:fishing_rod` | Fishing rod ×1 | Branch ×2, Cord ×2, Flint ×1 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Bait `tools:bait` | Bait ×4 | Land ×1 | hands | — | 2 s | — | 1 | 0. Survival without tools | Bait (from red roe) `animals:bait_from_salmon_roe`, Bait (from a mussel) `animals:bait_from_mussel` |
| Ladder `tools:ladder` | Ladder ×2 | Branch ×4, Cord ×1 | hands | — | 3 s | — | 2 | 1. Primitive tools | — |
| Pit cover `tools:pit_cover` | Pit cover ×1 | Branch ×8, Fiber ×6 | hands | — | 6 s | Hunt 4 | 1 | 0. Survival without tools | — |
| Sling `tools:cord_sling` | Sling ×1 | Cord ×2, Fiber ×2 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Pebbles `tools:sling_stone` | Pebbles ×8 | Stone ×1 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Bird snare `tools:snare` | Bird snare ×1 | Branch ×2, Cord ×2 | hands | — | 4 s | Hunt 2 | 2 | 1. Primitive tools | — |
| Torch `tools:torch` | Torch ×1 | Branch ×1, Fiber ×2 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Live trap `tools:trap` | Live trap ×1 | Branch ×6, Cord ×2 | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Weather vane `tools:weather_vane` | Weather vane ×1 | Log ×1, Planks ×1, Cord ×1 | hands | — | 6 s | Craftsmanship 4 | 5 | 1. Primitive tools | — |
| Whetstone `tools:whetstone` | Whetstone ×1 | Stone ×1, Sand ×1 | hands | — | 5 s | — | 1 | 0. Survival without tools | — |
| Woven pouch `tools:wicker_bag` | Woven pouch ×1 | Fiber ×6, Cord ×4 | hands | — | 8 s | Forage 1 | 2 | 1. Primitive tools | — |
| Wicker armchair `tools:wicker_chair` | Wicker armchair ×1 | Branch ×10, Fiber ×12, Cord ×2, Cloth ×1 | hands | — | 10 s | Forage 5 | 7 | 2. Wood, bone and leather | — |
| Folding screen `tools:wicker_screen` | Folding screen ×1 | Branch ×12, Fiber ×16, Cord ×4, Cloth ×1 | hands | — | 12 s | Forage 7 | 7 | 2. Wood, bone and leather | — |
| Workbench `tools:workbench` | Workbench ×1 | Branch ×8, Cord ×2 | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Trophy board `animals:trophy_board` | Trophy board ×1 | Planks ×2, Cord ×1 | Workbench | — | 5 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Insect net `animals:cord_net` | Insect net ×1 | Branch ×2, Cord ×3 | hands | — | 5 s | Craftsmanship 2 | 2 | 1. Primitive tools | — |
| Insect frame `animals:insect_frame` | Insect frame ×2 | Planks ×1 | Workbench | — | 4 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Insect case `animals:insect_case` | Insect case ×1 | Planks ×3, Cord ×1 | Workbench | — | 8 s | Craftsmanship 5 | 5 | 1. Primitive tools | — |
| Wall flag `tools:banner_small` | Wall flag ×1 | Cloth ×1, Planks ×1, Cord ×1 | Workbench | — | 4 s | Craftsmanship 3 | 7 | 2. Wood, bone and leather | — |
| Team banner `tools:banner` | Team banner ×1 | Log ×1, Cloth ×2, Cord ×1 | Workbench | — | 6 s | Craftsmanship 5 | 7 | 2. Wood, bone and leather | — |
| Great banner `tools:banner_large` | Great banner ×1 | Log ×2, Cloth ×4, Cord ×2 | Workbench | — | 8 s | Craftsmanship 7 | 7 | 2. Wood, bone and leather | — |
| Big chest `tools:big_chest` | Big chest ×1 | Planks ×14, Cord ×2 | Workbench | — | 16 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Bloomery `tools:bloomery` | Bloomery ×1 | Clay ×8, Stone ×10, Brick ×6 | Workbench | — | 14 s | Smithing 6 | 5 | 3. Pottery and early metalworking | — |
| Wooden bow `tools:wooden_bow` | Wooden bow ×1 | Planks ×1, Cord ×2 | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Arrows `tools:arrow` | Arrow ×4 | Branch ×1, Flint ×1, Fiber ×1 | Workbench | — | 4 s | — | 3 | 1. Primitive tools | Fletched arrows `tools:arrow_from_feather`, Bone-tipped arrows `tools:arrow_from_bone` |
| Fletched arrows `tools:arrow_from_feather` | Arrow ×6 | Branch ×1, Flint ×1, Feather ×1 | Workbench | — | 5 s | — | 3 | 1. Primitive tools | Arrows `tools:arrow`, Bone-tipped arrows `tools:arrow_from_bone` |
| Carved door “Sun” `tools:carved_door_sun` | Carved door “Sun” ×1 | Planks ×6 | Workbench | knife | 12 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved door 2×2 “Sun” `tools:carved_door_sun_2x2` | Carved door 2×2 “Sun” ×1 | Planks ×12 | Workbench | knife | 18 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved door “Branch” `tools:carved_door_vine` | Carved door “Branch” ×1 | Planks ×6 | Workbench | knife | 12 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved door 2×2 “Branch” `tools:carved_door_vine_2x2` | Carved door 2×2 “Branch” ×1 | Planks ×12 | Workbench | knife | 18 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved door “Lozenges” `tools:carved_door_rhomb` | Carved door “Lozenges” ×1 | Planks ×6 | Workbench | knife | 12 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved door 2×2 “Lozenges” `tools:carved_door_rhomb_2x2` | Carved door 2×2 “Lozenges” ×1 | Planks ×12 | Workbench | knife | 18 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved shutters “Sun” `tools:carved_shutters_sun` | Carved shutters “Sun” ×1 | Planks ×4 | Workbench | knife | 10 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved shutters “Branch” `tools:carved_shutters_vine` | Carved shutters “Branch” ×1 | Planks ×4 | Workbench | knife | 10 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Carved shutters “Lozenges” `tools:carved_shutters_rhomb` | Carved shutters “Lozenges” ×1 | Planks ×4 | Workbench | knife | 10 s | Chopping 7 | 5 | 1. Primitive tools | — |
| Cellar bin `tools:cellar_bin` | Cellar bin ×1 | Planks ×8, Clay ×6 | Workbench | — | 14 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Chest `tools:chest` | Chest ×1 | Planks ×6 | Workbench | — | 8 s | — | 5 | 1. Primitive tools | — |
| Box for travellers `tools:travel_box` | Box for travellers ×1 | Planks ×5 | Workbench | — | 8 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Bandana `tools:bandana` | Bandana ×1 | Cloth ×1 | Workbench | bone needle (wear 1) | 3 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Hood `tools:hood` | Hood ×1 | Cloth ×2, Cord ×1 | Workbench | bone needle (wear 1) | 6 s | Craftsmanship 3 | 7 | 2. Wood, bone and leather | — |
| Linen shirt `tools:linen_shirt` | Linen shirt ×1 | Cloth ×3, Cord ×1 | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Kilt `tools:kilt` | Kilt ×1 | Cloth ×3, Cord ×1 | Workbench | bone needle (wear 1) | 8 s | Craftsmanship 3 | 7 | 2. Wood, bone and leather | — |
| Linen trousers `tools:linen_trousers` | Linen trousers ×1 | Cloth ×3, Cord ×1 | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Door `tools:door` | Door ×1 | Planks ×4 | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Door 2×2 `tools:door_2x2` | Door 2×2 ×1 | Planks ×8 | Workbench | — | 8 s | Building 1 | 5 | 1. Primitive tools | — |
| Door 2×3 `tools:door_2x3` | Door 2×3 ×1 | Planks ×12 | Workbench | — | 10 s | Building 1 | 5 | 1. Primitive tools | — |
| Gate 3×3 `tools:door_3x3` | Gate 3×3 ×1 | Planks ×18 | Workbench | — | 14 s | Building 1 | 5 | 1. Primitive tools | — |
| Drying rack `tools:drying_rack` | Drying rack ×1 | Branch ×8, Cord ×3 | Workbench | — | 8 s | — | 3 | 1. Primitive tools | — |
| Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass` | Raw meat ×1; by-product: Bone ×1 (50%); by-product: Hide ×1 (30%) | Small carcass ×1 | hands | — | 3 s | — | 1 | 0. Survival without tools | Raw meat (butcher a carcass) `animals:raw_meat_from_carcass`, Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass`, Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass`, Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass`, Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass`, Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` |
| Raw meat (butcher a carcass) `animals:raw_meat_from_carcass` | Raw meat ×5; by-product: Hide ×1; by-product: Bone ×3; by-product: Fat ×2; by-product: Tooth ×2 | Carcass ×1 | hands | knife (wear 2) | 10 s | — | 3 | 1. Primitive tools | Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass`, Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass`, Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass`, Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass`, Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass`, Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` |
| Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass` | Raw meat ×5; by-product: Bear hide ×1; by-product: Bone ×3; by-product: Fat ×2; by-product: Tooth ×2 | Bear carcass ×1 | hands | knife (wear 2) | 10 s | — | 3 | 1. Primitive tools | Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass`, Raw meat (butcher a carcass) `animals:raw_meat_from_carcass`, Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass`, Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass`, Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass`, Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` |
| Bird call `animals:bird_call` | Bird call ×1 | Branch ×1, Cord ×1 | hands | knife | 4 s | Craftsmanship 2 | 3 | 1. Primitive tools | — |
| Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass` | Raw meat ×3; by-product: Goose down ×2; by-product: Feather ×2; by-product: Bone ×1 (50%) | Goose carcass ×1 | hands | — | 4 s | — | 1 | 0. Survival without tools | Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass`, Raw meat (butcher a carcass) `animals:raw_meat_from_carcass`, Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass`, Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass`, Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass`, Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` |
| Down jacket `animals:down_jacket` | Down jacket ×1 | Goose down ×8, Cloth ×4, Cord ×1 | Workbench | bone needle (wear 3) | 16 s | Craftsmanship 5 | 7 | 2. Wood, bone and leather | — |
| Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass` | Raw meat ×9; by-product: Hide ×2; by-product: Bone ×5; by-product: Fat ×3 | Moose's body ×1 | hands | knife (wear 3) | 16 s | — | 3 | 1. Primitive tools | Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass`, Raw meat (butcher a carcass) `animals:raw_meat_from_carcass`, Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass`, Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass`, Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass`, Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` |
| Smokehouse `animals:smokehouse` | Smokehouse ×1 | Stone ×10, Clay ×4, Planks ×6, Cord ×2 | Workbench | — | 12 s | Cook 3 | 5 | 1. Primitive tools | — |
| Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass` | Raw meat ×9; by-product: Lard ×4; by-product: Fat ×3; by-product: Hide ×1; by-product: Bone ×3 | Pig carcass ×1 | hands | knife (wear 2) | 12 s | — | 3 | 1. Primitive tools | Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass`, Raw meat (butcher a carcass) `animals:raw_meat_from_carcass`, Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass`, Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass`, Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass`, Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` |
| Compost bin `plants:compost_bin` | Compost bin ×1 | Planks ×6, Branch ×4, Cord ×2 | Workbench | — | 10 s | Farm 2 | 5 | 1. Primitive tools | — |
| Fibre from weeds `plants:fiber_from_weeds` | Fiber ×1 | Weeds ×2 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Bear cloak `tools:bear_cloak` | Bear cloak ×1 | Bear hide ×2, Leather ×1, Cord ×2 | Workbench | bone needle (wear 3) | 20 s | Hunt 8 | 5 | 2. Wood, bone and leather | — |
| Grass bedding `tools:grass_mat` | Grass bedding ×1 | Fiber ×10, Cord ×2 | hands | — | 8 s | — | 2 | 1. Primitive tools | — |
| Fur sleeping bag `tools:fur_bedroll` | Fur sleeping bag ×1 | Hide ×3, Cord ×2 | hands | bone needle (wear 2) | 14 s | — | 4 | 1. Primitive tools | — |
| Game board `tools:game_board` | Game board ×1 | Planks ×1, Branch ×4 | hands | knife | 8 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Game table `tools:game_table` | Game table ×1 | Planks ×5, Branch ×4 | Workbench | — | 10 s | Craftsmanship 5 | 5 | 1. Primitive tools | — |
| Pack of cards `tools:card_deck` | Pack of cards ×1 | Paper ×6 | hands | knife | 8 s | Craftsmanship 4 | 5 | 2. Wood, bone and leather | — |
| Card table `tools:card_table` | Card table ×1 | Planks ×8, Cloth ×2, Branch ×4 | Workbench | — | 14 s | Craftsmanship 6 | 7 | 2. Wood, bone and leather | — |
| Blank book `tools:blank_book` | Blank book ×1 | Paper ×6, Leather ×1, Cloth ×1 | Workbench | — | 6 s | Craftsmanship 2 | 7 | 2. Wood, bone and leather | — |
| Treasure chest `tools:cache_box` | Treasure chest ×1 | Planks ×4, Paper ×1 | hands | — | 2 s | Craftsmanship 4 | 5 | 2. Wood, bone and leather | — |
| Tallow candle `tools:tallow_candle` | Tallow candle ×1 | Fat ×1, Fiber ×1 | hands | — | 3 s | — | 4 | 1. Primitive tools | — |
| Pumpkin lantern `plants:pumpkin_lantern` | Pumpkin lantern ×1 | Pumpkin ×1, Tallow candle ×1 | hands | knife | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Pumpkin scarecrow `plants:pumpkin_scarecrow` | Pumpkin scarecrow ×1 | Planks ×2, Fiber ×6, Cloth ×2, Pumpkin ×1 | Workbench | — | 12 s | Farm 2 | 7 | 2. Wood, bone and leather | — |
| Canvas backpack `tools:canvas_backpack` | Canvas backpack ×1 | Cloth ×4, Leather ×2, Cord ×2 | hands | bone needle (wear 3) | 14 s | Craftsmanship 2 | 7 | 2. Wood, bone and leather | — |
| Composite bow `tools:composite_bow` | Composite bow ×1 | Wooden bow ×1, Bone ×2, Bone glue ×1, Leather ×1 | Workbench | — | 10 s | Craftsmanship 8 | 9 | 3. Pottery and early metalworking | — |
| Bone-tipped arrows `tools:arrow_from_bone` | Arrow ×4 | Branch ×1, Bone ×1, Fiber ×1 | Workbench | — | 4 s | — | 3 | 1. Primitive tools | Arrows `tools:arrow`, Fletched arrows `tools:arrow_from_feather` |
| Carved hare `tools:figurine_hare` | Carved hare ×1 | Log ×1 | hands | knife | 6 s | Craftsmanship 1 | 4 | 1. Primitive tools | — |
| Carved duck `tools:figurine_duck` | Carved duck ×1 | Log ×1 | hands | knife | 6 s | Craftsmanship 2 | 4 | 1. Primitive tools | — |
| Carved horse `tools:figurine_horse` | Carved horse ×1 | Log ×1 | hands | knife | 8 s | Craftsmanship 3 | 4 | 1. Primitive tools | — |
| Carved figure `tools:figurine_person` | Carved figure ×1 | Log ×1 | hands | knife | 8 s | Craftsmanship 4 | 4 | 1. Primitive tools | — |
| Carved fox `tools:figurine_fox` | Carved fox ×1 | Log ×1 | hands | knife | 10 s | Craftsmanship 5 | 4 | 1. Primitive tools | — |
| Carved deer `tools:figurine_deer` | Carved deer ×1 | Log ×1 | hands | knife | 10 s | Craftsmanship 6 | 4 | 1. Primitive tools | — |
| Carved bear `tools:figurine_bear` | Carved bear ×1 | Log ×1 | hands | knife | 12 s | Craftsmanship 7 | 4 | 1. Primitive tools | — |
| Figurine shelf `tools:figurine_shelf` | Figurine shelf ×1 | Planks ×3 | Workbench | — | 6 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Fireplace `tools:fireplace` | Fireplace ×1 | Brick ×8, Stone ×4, Clay ×2 | Workbench | — | 10 s | Craftsmanship 3 | 5 | 3. Pottery and early metalworking | — |
| Floating lanterns `tools:floating_lantern` | Floating lantern ×2 | Cloth ×1, Branch ×2, Tallow candle ×1 | hands | — | 5 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Forge `tools:forge` | Forge ×1 | Brick ×12, Stone ×8, Clay ×4 | Workbench | — | 12 s | Craftsmanship 2 | 5 | 3. Pottery and early metalworking | — |
| Packs `animals:packs` | Packs ×1 | Leather ×2, Cloth ×5, Cord ×4 | Workbench | bone needle (wear 3) | 14 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Cart `animals:cart` | Cart ×1 | Planks ×16, Iron ingot ×4, Leather ×2, Cord ×4 | Workbench | axe (wear 6) | 30 s | Craftsmanship 5 | 13 | 5. Iron | — |
| Saddle `animals:saddle` | Saddle ×1 | Leather ×5, Planks ×2, Iron ingot ×2, Cord ×2 | Workbench | bone needle (wear 4) | 18 s | Craftsmanship 3 | 13 | 5. Iron | — |
| Saddlebags `animals:saddlebags` | Saddlebags ×1 | Leather ×3, Cloth ×3, Cord ×3 | Workbench | bone needle (wear 3) | 14 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Bottle for a message `resources:post_bottle` | Bottle for a message ×1 | Glass bottle ×1, Branch ×1 | hands | — | 1 s | — | 1 | 0. Survival without tools | — |
| Anvil `tools:anvil` | Anvil ×1 | Iron ingot ×5, Log ×1 | Workbench | — | 10 s | Smithing 7 | 13 | 5. Iron | — |
| Gold block `materials:gold_block` | Gold block ×1 | Gold ingot ×3 | Anvil | — | 5 s | Smithing 9 | 14 | 5. Iron | — |
| Platinum block `materials:platinum_block` | Platinum block ×1 | Platinum ingot ×3 | Anvil | — | 5 s | Smithing 10 | 14 | 5. Iron | — |
| Silver block `materials:silver_block` | Silver block ×1 | Silver ingot ×3 | Anvil | — | 5 s | Smithing 9 | 14 | 5. Iron | — |
| Bellows `tools:bellows` | Bellows ×1 | Leather ×2, Planks ×4, Cord ×1 | Workbench | — | 10 s | Smithing 4 | 5 | 2. Wood, bone and leather | — |
| Turquoise beads `tools:turquoise_beads` | Turquoise beads ×1 | Turquoise ×2, Cord ×1 | hands | knife | 6 s | Craftsmanship 2 | 15 | 5. Iron | — |
| Amethyst pendant `tools:amethyst_pendant` | Amethyst pendant ×1 | Amethyst ×1, Silver ingot ×1, Cord ×1 | Anvil | — | 8 s | Smithing 8 | 15 | 5. Iron | — |
| Topaz bracelet `tools:topaz_bracelet` | Topaz bracelet ×1 | Topaz ×1, Gold ingot ×1 | Anvil | — | 8 s | Smithing 9 | 15 | 5. Iron | — |
| Emerald ring `tools:emerald_ring` | Emerald ring ×1 | Emerald ×1, Gold ingot ×1 | Anvil | — | 8 s | Smithing 9 | 15 | 5. Iron | — |
| Ruby diadem `tools:ruby_diadem` | Ruby diadem ×1 | Ruby ×2, Gold ingot ×2 | Anvil | — | 10 s | Smithing 10 | 15 | 6. Steel | — |
| Glass jar `tools:glow_lamp_empty` | Glass jar ×1 | Glass ×2, Cord ×1 | Workbench | — | 6 s | Craftsmanship 4 | 7 | 3. Pottery and early metalworking | — |
| Mushroom lamp `tools:glow_lamp` | Mushroom lamp ×1 | Glass jar ×1, Glowing mushroom ×4 | hands | — | 2 s | Craftsmanship 4 | 8 | 3. Pottery and early metalworking | — |
| Gold pan `tools:gold_pan` | Gold pan ×1 | Log ×1 | hands | knife | 8 s | Craftsmanship 1 | 4 | 1. Primitive tools | Gold pan of planks `tools:gold_pan_from_planks` |
| Gold pan of planks `tools:gold_pan_from_planks` | Gold pan ×1 | Planks ×2 | Workbench | — | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | Gold pan `tools:gold_pan` |
| Copper gold pan `tools:copper_gold_pan` | Copper gold pan ×1 | Copper ingot ×2 | Workbench | — | 8 s | Smithing 2 | 7 | 3. Pottery and early metalworking | — |
| Rope with a grappling hook `tools:grapple` | Rope with a grappling hook ×1 | Copper ingot ×1, Cord ×6 | Workbench | — | 8 s | Craftsmanship 3 | 7 | 3. Pottery and early metalworking | — |
| Greenhouse `tools:greenhouse` | Greenhouse ×1 | Glass ×12, Planks ×8, Cord ×4 | Workbench | — | 20 s | Farm 4 | 7 | 3. Pottery and early metalworking | — |
| Hatch `tools:hatch` | Hatch ×1 | Planks ×3 | Workbench | — | 4 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Hatch 2×2 `tools:hatch_2x2` | Hatch 2×2 ×1 | Planks ×10 | Workbench | — | 8 s | Building 1 | 5 | 1. Primitive tools | — |
| Fur hat `tools:fur_hat` | Fur hat ×1 | Hide ×1, Cord ×1 | Workbench | bone needle (wear 1) | 6 s | — | 4 | 1. Primitive tools | — |
| Fur coat `tools:fur_coat` | Fur coat ×1 | Hide ×3, Leather ×1, Cord ×2 | Workbench | bone needle (wear 3) | 16 s | Craftsmanship 2 | 5 | 2. Wood, bone and leather | — |
| Leather trousers `tools:leather_trousers` | Leather trousers ×1 | Leather ×2, Cord ×1 | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 2 | 5 | 2. Wood, bone and leather | — |
| Fur boots `tools:fur_boots` | Fur boots ×1 | Hide ×1, Leather ×1, Cord ×1 | Workbench | bone needle (wear 2) | 8 s | Craftsmanship 2 | 5 | 2. Wood, bone and leather | — |
| Leather hat `tools:leather_hat` | Leather hat ×1 | Leather ×1, Cord ×1 | Workbench | bone needle (wear 1) | 6 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather vest `tools:leather_vest` | Leather vest ×1 | Leather ×2, Cord ×2 | Workbench | bone needle (wear 2) | 10 s | Craftsmanship 3 | 5 | 2. Wood, bone and leather | — |
| Leather apron `tools:apron` | Leather apron ×1 | Leather ×2, Cord ×1 | Workbench | bone needle (wear 1) | 6 s | Craftsmanship 3 | 5 | 2. Wood, bone and leather | — |
| Sandals `tools:sandals` | Sandals ×1 | Leather ×1, Cord ×2 | Workbench | bone needle (wear 1) | 5 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Moccasins `tools:moccasins` | Moccasins ×1 | Leather ×2, Cord ×1 | Workbench | bone needle (wear 1) | 7 s | Craftsmanship 2 | 5 | 2. Wood, bone and leather | — |
| High boots `tools:high_boots` | High boots ×1 | Leather ×3, Cord ×1 | Workbench | bone needle (wear 2) | 12 s | Craftsmanship 3 | 5 | 2. Wood, bone and leather | — |
| Stone hoe `tools:stone_hoe` | Stone hoe ×1 | Flint ×1, Branch ×1, Cord ×1 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper hoe `tools:copper_hoe` | Copper hoe ×1 | Copper ingot ×1, Planks ×1 | Workbench | — | 5 s | Smithing 4 | 7 | 3. Pottery and early metalworking | — |
| Iron hoe `tools:iron_hoe` | Iron hoe ×1 | Iron ingot ×1, Planks ×1 | Anvil | — | 5 s | Smithing 8 | 14 | 5. Iron | — |
| Ice lantern `tools:ice_lantern` | Ice lantern ×1 | Ice ×2, Tallow candle ×1 | hands | knife | 5 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Ice swan `tools:ice_swan` | Ice swan ×1 | Ice ×6 | hands | knife | 10 s | Craftsmanship 3 | 3 | 1. Primitive tools | — |
| Ice deer `tools:ice_deer` | Ice deer ×1 | Ice ×6 | hands | knife | 12 s | Craftsmanship 5 | 3 | 1. Primitive tools | — |
| Ice mammoth `tools:ice_mammoth` | Ice mammoth ×1 | Ice ×6 | hands | knife | 14 s | Craftsmanship 8 | 3 | 1. Primitive tools | — |
| Ice pick `tools:ice_pick` | Ice pick ×1 | Branch ×2, Stone ×2, Cord ×1 | hands | — | 4 s | Craftsmanship 1 | 2 | 1. Primitive tools | — |
| Ice auger `tools:ice_auger` | Ice auger ×1 | Copper ingot ×2, Planks ×1 | Workbench | — | 6 s | Fishing 2 | 7 | 3. Pottery and early metalworking | — |
| Winter rod `tools:winter_rod` | Winter rod ×1 | Branch ×1, Cord ×2, Flint ×1 | hands | — | 4 s | Fishing 2 | 2 | 1. Primitive tools | — |
| Ivory-handled axe `tools:ivory_axe` | Ivory-handled axe ×1 | Steel ingot ×2, Mammoth tusk ×1 | Anvil | — | 6 s | Smithing 9 | 15 | 6. Steel | — |
| Ivory-handled pickaxe `tools:ivory_pickaxe` | Ivory-handled pickaxe ×1 | Steel ingot ×3, Mammoth tusk ×1 | Anvil | — | 7 s | Smithing 9 | 15 | 6. Steel | — |
| Ivory-handled shovel `tools:ivory_shovel` | Ivory-handled shovel ×1 | Steel ingot ×2, Mammoth tusk ×1 | Anvil | — | 6 s | Smithing 9 | 15 | 6. Steel | — |
| Ivory-handled knife `tools:ivory_knife` | Ivory-handled knife ×1 | Steel ingot ×1, Mammoth tusk ×1 | Anvil | — | 5 s | Smithing 9 | 15 | 6. Steel | — |
| Ivory-handled sword `tools:ivory_sword` | Ivory-handled sword ×1 | Steel ingot ×2, Mammoth tusk ×1 | Anvil | — | 6 s | Smithing 9 | 15 | 6. Steel | — |
| Ivory flute `tools:ivory_flute` | Ivory flute ×1 | Mammoth tusk ×1 | hands | knife | 8 s | Craftsmanship 5 | 15 | 5. Iron | — |
| Ivory seal `tools:ivory_seal` | Ivory seal ×2 | Mammoth tusk ×1 | hands | knife | 10 s | Craftsmanship 6 | 15 | 5. Iron | — |
| Ivory owl `tools:ivory_owl` | Ivory owl ×2 | Mammoth tusk ×1 | hands | knife | 11 s | Craftsmanship 7 | 15 | 5. Iron | — |
| Ivory mammoth `tools:ivory_mammoth` | Ivory mammoth ×2 | Mammoth tusk ×1 | hands | knife | 12 s | Craftsmanship 9 | 15 | 5. Iron | — |
| Tusk arch `tools:tusk_arch` | Tusk arch ×1 | Mammoth tusk ×2, Stone ×4 | Workbench | — | 10 s | Craftsmanship 10 | 15 | 5. Iron | — |
| Shell beads `tools:shell_beads` | Shell beads ×1 | Seashell ×6, Cord ×1 | hands | knife | 6 s | — | 3 | 1. Primitive tools | — |
| Tooth necklace `tools:tooth_necklace` | Tooth necklace ×1 | Tooth ×4, Cord ×1 | hands | knife | 6 s | — | 4 | 1. Primitive tools | — |
| Bone amulet `tools:bone_amulet` | Bone amulet ×1 | Bone ×1, Cord ×1 | hands | knife | 8 s | — | 3 | 1. Primitive tools | — |
| Braided bracelet `tools:bracelet` | Braided bracelet ×1 | Cord ×2 | hands | — | 3 s | Forage 1 | 2 | 1. Primitive tools | — |
| Copper ring `tools:copper_ring` | Copper ring ×1 | Copper ingot ×1 | Workbench | — | 5 s | Craftsmanship 6 | 7 | 3. Pottery and early metalworking | — |
| Feather ornament `tools:hair_feather` | Feather ornament ×1 | Feather ×1, Cord ×1 | hands | — | 2 s | — | 2 | 1. Primitive tools | — |
| Kiln `tools:kiln` | Kiln ×1 | Stone ×8, Clay ×4 | Workbench | — | 10 s | Craftsmanship 2 | 3 | 1. Primitive tools | — |
| Raft `tools:raft` | Raft ×1 | Log ×6, Cord ×4 | hands | — | 10 s | Chopping 1 | 4 | 1. Primitive tools | — |
| Rowing boat `tools:boat` | Rowing boat ×1 | Planks ×15, Tar ×2 | Workbench | — | 20 s | Craftsmanship 7 | 9 | 3. Pottery and early metalworking | — |
| Drip barrel `tools:drip_barrel` | Drip barrel ×1 | Planks ×6, Cord ×2, Tar ×1 | Workbench | — | 10 s | Farm 3 | 9 | 3. Pottery and early metalworking | — |
| Fire arrows `tools:fire_arrow` | Fire arrow ×6 | Arrow ×6, Cloth ×1, Tar ×1 | Workbench | — | 4 s | — | 9 | 3. Pottery and early metalworking | — |
| Small fishing net `tools:small_fishing_net` | Small fishing net ×1 | Cord ×8, Stone ×2 | hands | — | 10 s | Fishing 5 | 2 | 1. Primitive tools | — |
| Fishing net `tools:fishing_net` | Fishing net ×1 | Cord ×10, Cloth ×2, Stone ×3 | hands | — | 14 s | Fishing 7 | 7 | 2. Wood, bone and leather | — |
| Big fishing net `tools:big_fishing_net` | Big fishing net ×1 | Cord ×16, Tar ×3, Stone ×5 | hands | — | 20 s | Fishing 9 | 9 | 3. Pottery and early metalworking | — |
| Kite `tools:kite` | Kite ×1 | Branch ×2, Cloth ×2, Cord ×3 | Workbench | — | 8 s | Craftsmanship 2 | 7 | 2. Wood, bone and leather | — |
| Lantern `tools:lantern` | Lantern ×1 | Glass ×2, Copper ingot ×1, Tar ×1 | Workbench | — | 8 s | Craftsmanship 4 | 9 | 3. Pottery and early metalworking | — |
| Leather bag `tools:leather_bag` | Leather bag ×1 | Leather ×3, Cord ×2 | hands | bone needle (wear 2) | 10 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Leather sling `tools:leather_sling` | Leather sling ×1 | Leather ×1, Cord ×1 | hands | bone needle (wear 1) | 5 s | Craftsmanship 2 | 5 | 2. Wood, bone and leather | — |
| Fish spear `tools:bone_leister` | Fish spear ×1 | Branch ×2, Bone ×3, Cord ×2 | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Long rope `tools:long_rope` | Long rope ×1 | Iron ingot ×1, Cord ×14 | Workbench | — | 12 s | Craftsmanship 5 | 13 | 5. Iron | — |
| Loom `tools:loom` | Loom ×1 | Planks ×6, Branch ×4, Cord ×4 | Workbench | — | 10 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Table `tools:table` | Table ×1 | Planks ×4 | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Stool `tools:stool` | Stool ×1 | Planks ×2 | Workbench | — | 3 s | — | 5 | 1. Primitive tools | — |
| Bed `tools:wooden_bed` | Bed ×1 | Planks ×6, Cloth ×2 | Workbench | — | 8 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Cupboard `tools:cupboard` | Cupboard ×1 | Planks ×6 | Workbench | — | 8 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Wide cupboard `tools:wide_cupboard` | Wide cupboard ×1 | Planks ×10 | Workbench | — | 12 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Barrel `tools:barrel` | Barrel ×1 | Planks ×4, Cord ×2 | Workbench | — | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Rug `tools:rug` | Rug ×1 | Cloth ×2 | Loom | — | 5 s | Craftsmanship 3 | 7 | 2. Wood, bone and leather | — |
| Pillow `tools:pillow` | Pillow ×1 | Cloth ×1, Feather ×6 | hands | bone needle | 6 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | Kapok pillow `tools:pillow_from_kapok` |
| Chair `tools:wooden_chair` | Chair ×1 | Planks ×3 | Workbench | — | 4 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Bench `tools:wooden_bench` | Bench ×1 | Planks ×4 | Workbench | — | 5 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Hide rug `tools:hide_rug` | Hide rug ×1 | Hide ×2 | Workbench | — | 4 s | Craftsmanship 1 | 3 | 1. Primitive tools | — |
| Hide on the wall `tools:wall_hide` | Hide on the wall ×1 | Hide ×1, Branch ×2, Cord ×1 | Workbench | — | 4 s | Craftsmanship 1 | 3 | 1. Primitive tools | — |
| Brine tub `tools:brine_tub` | Brine tub ×1 | Planks ×4, Cord ×2, Stone ×1 | Workbench | — | 7 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Stone bench `tools:stone_bench` | Stone bench ×1 | Cut stone ×6 | Workbench | — | 8 s | Digging 3 | 4 | 1. Primitive tools | — |
| Stone table `tools:stone_table` | Stone table ×1 | Cut stone ×10 | Workbench | — | 12 s | Digging 3 | 4 | 1. Primitive tools | — |
| Stone bed `tools:stone_bed` | Stone bed ×1 | Cut stone ×10, Cloth ×2 | Workbench | — | 12 s | Digging 3 | 7 | 2. Wood, bone and leather | — |
| Iron chair `tools:iron_chair` | Iron chair ×1 | Iron ingot ×3, Cloth ×1 | Anvil | — | 8 s | Smithing 8 | 14 | 5. Iron | — |
| Iron bed `tools:iron_bed` | Iron bed ×1 | Iron ingot ×6, Cloth ×2 | Anvil | — | 14 s | Smithing 9 | 14 | 5. Iron | — |
| Safe `tools:iron_safe` | Safe ×1 | Iron ingot ×10 | Anvil | — | 16 s | Smithing 10 | 14 | 5. Iron | — |
| Dutch stove `tools:brick_stove` | Dutch stove ×1 | Brick ×12, Iron ingot ×1, Clay ×2 | Workbench | — | 12 s | Craftsmanship 9 | 13 | 5. Iron | — |
| Door wreath `tools:door_wreath` | Door wreath ×1 | Branch ×3, Cord ×1 | hands | — | 3 s | Forage 1 | 2 | 1. Primitive tools | — |
| Bookcase `tools:bookcase` | Bookcase ×1 | Planks ×6 | Workbench | — | 8 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Wide bookcase `tools:wide_bookcase` | Wide bookcase ×1 | Planks ×10 | Workbench | — | 12 s | Craftsmanship 5 | 5 | 1. Primitive tools | — |
| Wall shelf `tools:wall_shelf` | Wall shelf ×1 | Planks ×2, Cord ×1 | Workbench | — | 3 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Feather bed `tools:feather_bed` | Feather bed ×1 | Kapok ×12, Cloth ×4 | hands | bone needle (wear 2) | 10 s | Craftsmanship 7 | 7 | 2. Wood, bone and leather | — |
| Kapok pillow `tools:pillow_from_kapok` | Pillow ×1 | Cloth ×1, Kapok ×4 | hands | bone needle | 6 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | Pillow `tools:pillow` |
| Swimming vest `tools:swim_vest` | Swimming vest ×1 | Kapok ×10, Cloth ×2, Cord ×1 | hands | bone needle | 8 s | Craftsmanship 5 | 7 | 2. Wood, bone and leather | — |
| Sky iron knife `tools:sky_knife` | Sky iron knife ×1 | Meteoric iron ×3, Planks ×1 | Anvil | — | 8 s | Smithing 7 | 15 | 5. Iron | — |
| Pallasite lamp `tools:pallasite_lamp` | Pallasite lamp ×1 | Meteoric iron ×2, Glass ×1, Tallow candle ×1 | Anvil | — | 10 s | Smithing 9 | 15 | 5. Iron | — |
| Singing bowl `tools:singing_bowl` | Singing bowl ×1 | Meteoric iron ×4, Cloth ×1 | Anvil | — | 12 s | Smithing 8 | 15 | 5. Iron | — |
| Piece of the sky `tools:sky_shard` | Piece of the sky ×1 | Meteoric iron ×1, Planks ×1 | Anvil | — | 6 s | Smithing 8 | 15 | 5. Iron | — |
| Blank notes `tools:blank_note` | Blank note ×2 | Paper ×1, Charcoal ×1 | hands | — | 1 s | — | 5 | 3. Pottery and early metalworking | — |
| Note board `tools:note_board` | Note board ×1 | Planks ×5, Branch ×2 | Workbench | — | 8 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Wall note board `tools:wall_note_board` | Wall note board ×1 | Planks ×4 | Workbench | — | 6 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Obsidian knife `tools:obsidian_knife` | Obsidian knife ×1 | Obsidian ×1, Branch ×1, Cord ×1 | Workbench | — | 5 s | Craftsmanship 7 | 15 | 6. Steel | — |
| Obsidian sword `tools:obsidian_sword` | Obsidian sword ×1 | Obsidian ×4, Planks ×1, Cord ×1 | Workbench | — | 6 s | Craftsmanship 8 | 15 | 6. Steel | — |
| Obsidian mirror `tools:mirror_obsidian` | Obsidian mirror ×1 | Obsidian ×4, Sand ×2 | Workbench | — | 6 s | Craftsmanship 8 | 15 | 6. Steel | — |
| Small canvas `tools:canvas_small` | Small canvas ×1 | Cloth ×1, Planks ×1 | Workbench | — | 4 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Wide canvas `tools:canvas_wide` | Wide canvas ×1 | Cloth ×2, Planks ×2 | Workbench | — | 5 s | Craftsmanship 5 | 7 | 2. Wood, bone and leather | — |
| Tall canvas `tools:canvas_tall` | Tall canvas ×1 | Cloth ×2, Planks ×2 | Workbench | — | 5 s | Craftsmanship 6 | 7 | 2. Wood, bone and leather | — |
| Large canvas `tools:canvas_large` | Large canvas ×1 | Cloth ×3, Planks ×3 | Workbench | — | 6 s | Craftsmanship 8 | 7 | 2. Wood, bone and leather | — |
| Tiny canvas `tools:canvas_mini` | Tiny canvas ×4 | Cloth ×1, Planks ×1 | Workbench | — | 3 s | Craftsmanship 3 | 7 | 2. Wood, bone and leather | — |
| Strip canvas `tools:canvas_mini_wide` | Strip canvas ×2 | Cloth ×1, Planks ×1 | Workbench | — | 3 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Narrow canvas `tools:canvas_mini_tall` | Narrow canvas ×2 | Cloth ×1, Planks ×1 | Workbench | — | 3 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Broad canvas `tools:canvas_broad` | Broad canvas ×1 | Cloth ×4, Planks ×4 | Workbench | — | 7 s | Craftsmanship 9 | 7 | 2. Wood, bone and leather | — |
| Full-length canvas `tools:canvas_upright` | Full-length canvas ×1 | Cloth ×4, Planks ×4 | Workbench | — | 7 s | Craftsmanship 9 | 7 | 2. Wood, bone and leather | — |
| Huge canvas `tools:canvas_huge` | Huge canvas ×1 | Cloth ×6, Planks ×6 | Workbench | — | 9 s | Craftsmanship 10 | 7 | 2. Wood, bone and leather | — |
| Potter's wheel `tools:potters_wheel` | Potter's wheel ×1 | Planks ×4, Stone ×4, Branch ×2 | Workbench | — | 8 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Raw pot `tools:raw_pot` | Raw pot ×1 | Clay ×3 | Potter's wheel | — | 5 s | Craftsmanship 2 | 6 | 1. Primitive tools | — |
| Raw crucible `materials:raw_crucible` | Raw crucible ×1 | Clay ×3, Sand ×1 | Potter's wheel | — | 5 s | Smithing 5 | 6 | 1. Primitive tools | — |
| Fish bowl `tools:fish_bowl` | Fish bowl ×1 | Glass ×4, Planks ×1, Sand ×1 | Workbench | — | 10 s | Fishing 8 | 7 | 3. Pottery and early metalworking | — |
| Aquarium `tools:aquarium` | Aquarium ×1 | Glass ×6, Planks ×4, Sand ×2 | Workbench | — | 12 s | Fishing 8 | 7 | 3. Pottery and early metalworking | — |
| Large aquarium `tools:large_aquarium` | Large aquarium ×1 | Glass ×10, Planks ×4, Bronze ingot ×2, Sand ×4 | Workbench | — | 16 s | Fishing 10 | 10 | 4. Bronze | — |
| Stone axe `tools:stone_axe` | Stone axe ×1 | Flint ×1, Branch ×2, Cord ×1 | Workbench | — | 5 s | — | 3 | 1. Primitive tools | — |
| Copper axe `tools:copper_axe` | Copper axe ×1 | Copper ingot ×2, Planks ×1 | Workbench | — | 6 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze axe `tools:bronze_axe` | Bronze axe ×1 | Bronze ingot ×2, Planks ×1 | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron axe `tools:iron_axe` | Iron axe ×1 | Iron ingot ×2, Planks ×1 | Anvil | — | 6 s | Smithing 7 | 14 | 5. Iron | — |
| Steel axe `tools:steel_axe` | Steel axe ×1 | Steel ingot ×2, Planks ×1 | Anvil | — | 6 s | Smithing 9 | 14 | 6. Steel | — |
| Bell `tools:bell` | Bell ×1 | Bronze ingot ×4, Planks ×4, Cord ×1 | Workbench | — | 12 s | Craftsmanship 10 | 10 | 4. Bronze | — |
| Pipe `tools:pipe` | Pipe ×1 | Branch ×1 | hands | knife | 4 s | Craftsmanship 1 | 3 | 1. Primitive tools | — |
| Drum `tools:drum` | Drum ×1 | Planks ×2, Hide ×1, Cord ×1 | Workbench | — | 6 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Gusli `tools:gusli` | Gusli ×1 | Planks ×3, Cord ×2 | Workbench | — | 8 s | Craftsmanship 6 | 5 | 1. Primitive tools | — |
| Flute `tools:flute` | Flute ×1 | Branch ×1, Cord ×1 | hands | knife | 5 s | Craftsmanship 3 | 3 | 1. Primitive tools | — |
| Kalimba `tools:kalimba` | Kalimba ×1 | Planks ×2, Copper ingot ×1 | Workbench | — | 7 s | Craftsmanship 5 | 7 | 3. Pottery and early metalworking | — |
| Lyre `tools:lyre` | Lyre ×1 | Planks ×3, Cord ×4 | Workbench | — | 9 s | Craftsmanship 8 | 5 | 1. Primitive tools | — |
| Bells `tools:bells` | Bells ×1 | Bronze ingot ×2, Planks ×1, Cord ×1 | Workbench | — | 10 s | Craftsmanship 9 | 10 | 4. Bronze | — |
| Flint knife `tools:flint_knife` | Flint knife ×1 | Flint ×1, Branch ×1, Cord ×1 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper knife `tools:copper_knife` | Copper knife ×1 | Copper ingot ×1, Planks ×1 | Workbench | — | 5 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze knife `tools:bronze_knife` | Bronze knife ×1 | Bronze ingot ×1, Planks ×1 | Workbench | — | 5 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron knife `tools:iron_knife` | Iron knife ×1 | Iron ingot ×1, Planks ×1 | Anvil | — | 5 s | Smithing 7 | 14 | 5. Iron | — |
| Steel knife `tools:steel_knife` | Steel knife ×1 | Steel ingot ×1, Planks ×1 | Anvil | — | 5 s | Smithing 9 | 14 | 6. Steel | — |
| Rocking chair `tools:rocking_chair` | Rocking chair ×1 | Red planks ×6 | Workbench | — | 10 s | Craftsmanship 6 | 16 | 5. Iron | — |
| Canopy bed `tools:canopy_bed` | Canopy bed ×1 | Red planks ×12, Cloth ×6, Feather bed ×1 | Workbench | — | 16 s | Craftsmanship 9 | 16 | 5. Iron | — |
| Grandfather clock `tools:tall_clock` | Grandfather clock ×1 | Red planks ×8, Glass ×1, Bronze ingot ×2 | Workbench | — | 16 s | Craftsmanship 10 | 16 | 5. Iron | — |
| Canoe `tools:canoe` | Canoe ×1 | Red planks ×14, Tar ×2 | Workbench | — | 20 s | Craftsmanship 8 | 16 | 5. Iron | — |
| Bronze mirror `tools:mirror_bronze` | Bronze mirror ×1 | Bronze ingot ×2 | Workbench | — | 6 s | Smithing 6 | 10 | 4. Bronze | — |
| Silver mirror `tools:mirror_silver` | Silver mirror ×1 | Silver ingot ×2 | Workbench | — | 6 s | Smithing 6 | 12 | 4. Bronze | — |
| Glass mirror `tools:mirror_glass` | Glass mirror ×1 | Glass ×2, Planks ×2 | Workbench | — | 5 s | Craftsmanship 5 | 7 | 3. Pottery and early metalworking | — |
| Music box `tools:music_box` | Music box ×1 | Planks ×2, Bronze ingot ×1 | Workbench | — | 12 s | Craftsmanship 9 | 10 | 4. Bronze | — |
| Bone needle `tools:bone_needle` | Bone needle ×1 | Bone ×1 | hands | knife (wear 1) | 3 s | — | 3 | 1. Primitive tools | — |
| Copper needle `tools:copper_needle` | Copper needle ×4 | Copper ingot ×1 | Workbench | — | 4 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze needle `tools:bronze_needle` | Bronze needle ×4 | Bronze ingot ×1 | Workbench | — | 4 s | Smithing 6 | 10 | 4. Bronze | — |
| Iron needle `tools:iron_needle` | Iron needle ×4 | Iron ingot ×1 | Anvil | — | 4 s | Smithing 8 | 14 | 5. Iron | — |
| Steel needle `tools:steel_needle` | Steel needle ×4 | Steel ingot ×1 | Anvil | — | 4 s | Smithing 10 | 14 | 6. Steel | — |
| Compass `tools:compass` | Compass ×1 | Iron needle ×1, Copper ingot ×1, Glass ×1 | Anvil | — | 8 s | Smithing 8 | 15 | 5. Iron | — |
| Water compass `tools:water_compass` | Water compass ×1 | Lodestone ×1, Log ×1 | hands | knife | 6 s | — | 4 | 1. Primitive tools | Water compass (needle) `tools:water_compass_from_bone_needle` |
| Water compass (needle) `tools:water_compass_from_bone_needle` | Water compass ×1 | Bone needle ×1, Log ×1 | hands | knife | 6 s | — | 4 | 1. Primitive tools | Water compass `tools:water_compass` |
| Raw oil lamp `tools:raw_oil_lamp` | Raw oil lamp ×1 | Clay ×2 | Potter's wheel | — | 4 s | Craftsmanship 2 | 6 | 1. Primitive tools | — |
| Stone pickaxe `tools:stone_pickaxe` | Stone pickaxe ×1 | Flint ×2, Branch ×2, Cord ×1 | Workbench | — | 6 s | — | 3 | 1. Primitive tools | — |
| Wooden pickaxe `tools:wooden_pickaxe` | Wooden pickaxe ×1 | Branch ×3, Cord ×1 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper pickaxe `tools:copper_pickaxe` | Copper pickaxe ×1 | Copper ingot ×3, Planks ×1 | Workbench | — | 7 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze pickaxe `tools:bronze_pickaxe` | Bronze pickaxe ×1 | Bronze ingot ×3, Planks ×1 | Workbench | — | 7 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron pickaxe `tools:iron_pickaxe` | Iron pickaxe ×1 | Iron ingot ×3, Planks ×1 | Anvil | — | 7 s | Smithing 7 | 14 | 5. Iron | — |
| Steel pickaxe `tools:steel_pickaxe` | Steel pickaxe ×1 | Steel ingot ×3, Planks ×1 | Anvil | — | 7 s | Smithing 9 | 14 | 6. Steel | — |
| Amber pendant `tools:amber_pendant` | Amber pendant ×1 | Amber ×1, Cord ×1 | hands | knife | 5 s | — | 3 | 1. Primitive tools | — |
| Gold ring `tools:gold_ring` | Gold ring ×1 | Gold ingot ×1 | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Silver ring `tools:silver_ring` | Silver ring ×1 | Silver ingot ×1 | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Rock crystal pendant `tools:crystal_pendant` | Rock crystal pendant ×1 | Rock crystal ×1, Silver ingot ×1, Cord ×1 | Anvil | — | 8 s | Smithing 8 | 14 | 5. Iron | — |
| Gold circlet `tools:gold_circlet` | Gold circlet ×1 | Gold ingot ×1, Rock crystal ×1 | Anvil | — | 8 s | Smithing 10 | 14 | 5. Iron | — |
| Gold goblet `tools:gold_goblet` | Gold goblet ×1 | Gold ingot ×2 | Anvil | — | 8 s | Smithing 10 | 14 | 5. Iron | — |
| Silver goblet `tools:silver_goblet` | Silver goblet ×1 | Silver ingot ×2 | Anvil | — | 8 s | Smithing 10 | 14 | 5. Iron | — |
| Wicker quiver `tools:wicker_quiver` | Wicker quiver ×1 | Fiber ×8, Cord ×2 | hands | — | 8 s | Hunt 3 | 2 | 1. Primitive tools | — |
| Hide quiver `tools:hide_quiver` | Hide quiver ×1 | Hide ×3, Cord ×2 | hands | bone needle (wear 2) | 10 s | Hunt 5 | 4 | 1. Primitive tools | — |
| Leather quiver `tools:leather_quiver` | Leather quiver ×1 | Leather ×3, Cord ×2, Bronze ingot ×1 | Workbench | bone needle (wear 2) | 12 s | Hunt 7 | 10 | 4. Bronze | — |
| Rain barrel `tools:rain_barrel` | Rain barrel ×1 | Planks ×5, Cord ×2 | Workbench | — | 6 s | — | 5 | 1. Primitive tools | — |
| Rain catcher `tools:rain_catcher` | Rain catcher ×1 | Branch ×4, Leather ×2, Cord ×2 | Workbench | — | 8 s | Craftsmanship 2 | 5 | 2. Wood, bone and leather | — |
| Rope arrow `tools:rope_arrow` | Rope arrow ×2 | Arrow ×2, Flint ×1, Cord ×2 | Workbench | — | 5 s | Craftsmanship 4 | 4 | 1. Primitive tools | — |
| Sap cup `tools:latex_cup` | Sap cup ×2 | Log ×1 | hands | knife | 4 s | Craftsmanship 2 | 4 | 1. Primitive tools | Sap cup from a coconut `tools:latex_cup_from_coconut` |
| Sap cup from a coconut `tools:latex_cup_from_coconut` | Sap cup ×2 | Coconut ×1 | hands | knife | 2 s | — | 3 | 1. Primitive tools | Sap cup `tools:latex_cup` |
| Rubber boots `tools:rubber_boots` | Rubber boots ×1 | Rubber ×4, Cloth ×2 | Workbench | — | 8 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Ball `tools:rubber_ball` | Ball ×1 | Rubber ×3 | Workbench | — | 5 s | Craftsmanship 6 | 5 | 1. Primitive tools | — |
| Scarecrow `tools:scarecrow` | Scarecrow ×1 | Planks ×2, Fiber ×10, Cloth ×2 | Workbench | — | 12 s | Farm 2 | 7 | 2. Wood, bone and leather | — |
| Stone scythe `tools:stone_scythe` | Stone scythe ×1 | Flint ×2, Branch ×2, Cord ×2 | Workbench | — | 6 s | — | 3 | 1. Primitive tools | — |
| Wooden scythe `tools:wooden_scythe` | Wooden scythe ×1 | Branch ×3, Cord ×2 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper scythe `tools:copper_scythe` | Copper scythe ×1 | Copper ingot ×2, Planks ×2 | Workbench | — | 7 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze scythe `tools:bronze_scythe` | Bronze scythe ×1 | Bronze ingot ×2, Planks ×2 | Workbench | — | 7 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron scythe `tools:iron_scythe` | Iron scythe ×1 | Iron ingot ×2, Planks ×2 | Anvil | — | 7 s | Smithing 7 | 14 | 5. Iron | — |
| Steel scythe `tools:steel_scythe` | Steel scythe ×1 | Steel ingot ×2, Planks ×2 | Anvil | — | 7 s | Smithing 9 | 14 | 6. Steel | — |
| Bronze shears `tools:bronze_shears` | Bronze shears ×1 | Bronze ingot ×2 | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron shears `tools:iron_shears` | Iron shears ×1 | Iron ingot ×2 | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Steel shears `tools:steel_shears` | Steel shears ×1 | Steel ingot ×2 | Anvil | — | 6 s | Smithing 10 | 14 | 6. Steel | — |
| Wicker shield `tools:wicker_shield` | Wicker shield ×1 | Branch ×4, Cord ×2 | hands | — | 6 s | — | 2 | 1. Primitive tools | — |
| Wooden shield `tools:wooden_shield` | Wooden shield ×1 | Planks ×3, Cord ×1 | Workbench | — | 6 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Copper shield `tools:copper_shield` | Copper shield ×1 | Copper ingot ×3, Planks ×1 | Workbench | — | 7 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze shield `tools:bronze_shield` | Bronze shield ×1 | Bronze ingot ×3, Planks ×1 | Workbench | — | 7 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron shield `tools:iron_shield` | Iron shield ×1 | Iron ingot ×3, Planks ×1 | Anvil | — | 7 s | Smithing 7 | 14 | 5. Iron | — |
| Steel shield `tools:steel_shield` | Steel shield ×1 | Steel ingot ×3, Planks ×1 | Anvil | — | 7 s | Smithing 10 | 14 | 6. Steel | — |
| Wooden shovel `tools:wooden_shovel` | Wooden shovel ×1 | Planks ×2, Branch ×1 | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Copper shovel `tools:copper_shovel` | Copper shovel ×1 | Copper ingot ×2, Planks ×1 | Workbench | — | 6 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze shovel `tools:bronze_shovel` | Bronze shovel ×1 | Bronze ingot ×2, Planks ×1 | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron shovel `tools:iron_shovel` | Iron shovel ×1 | Iron ingot ×2, Planks ×1 | Anvil | — | 6 s | Smithing 7 | 14 | 5. Iron | — |
| Steel shovel `tools:steel_shovel` | Steel shovel ×1 | Steel ingot ×2, Planks ×1 | Anvil | — | 6 s | Smithing 9 | 14 | 6. Steel | — |
| Stone sickle `tools:stone_sickle` | Stone sickle ×1 | Flint ×2, Branch ×1, Cord ×1 | hands | — | 4 s | — | 2 | 1. Primitive tools | — |
| Copper sickle `tools:copper_sickle` | Copper sickle ×1 | Copper ingot ×1, Branch ×1 | Workbench | — | 5 s | Smithing 4 | 7 | 3. Pottery and early metalworking | — |
| Iron sickle `tools:iron_sickle` | Iron sickle ×1 | Iron ingot ×1, Branch ×1 | Anvil | — | 5 s | Smithing 8 | 14 | 5. Iron | — |
| Sign `tools:sign` | Sign ×1 | Planks ×1, Branch ×1 | hands | — | 3 s | — | 5 | 1. Primitive tools | — |
| Signpost `tools:signpost` | Signpost ×1 | Planks ×1, Branch ×2 | hands | — | 4 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Wall board `tools:notice_board` | Wall board ×1 | Planks ×3 | Workbench | — | 5 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Bone skates `tools:skates` | Bone skates ×1 | Bone ×2, Hide ×1, Cord ×1 | hands | — | 10 s | Craftsmanship 2 | 2 | 1. Primitive tools | — |
| Iron skates `tools:iron_skates` | Iron skates ×1 | Iron ingot ×1, Hide ×1 | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Sky lanterns `tools:sky_lantern` | Sky lantern ×2 | Paper ×2, Branch ×1, Tallow candle ×1 | hands | — | 5 s | Craftsmanship 5 | 5 | 2. Wood, bone and leather | — |
| Round sky lanterns `tools:sky_lantern_round` | Round sky lantern ×2 | Paper ×2, Branch ×1, Tallow candle ×1 | hands | — | 5 s | Craftsmanship 5 | 5 | 2. Wood, bone and leather | — |
| Box sky lanterns `tools:sky_lantern_box` | Box sky lantern ×2 | Paper ×2, Branch ×1, Tallow candle ×1 | hands | — | 5 s | Craftsmanship 5 | 5 | 2. Wood, bone and leather | — |
| Snowshoes `tools:snowshoes` | Snowshoes ×1 | Branch ×4, Hide ×1, Cord ×2 | hands | — | 8 s | Craftsmanship 2 | 2 | 1. Primitive tools | — |
| Soapstone lamp `tools:soapstone_lamp` | Soapstone lamp ×1 | Soapstone ×3, Fat ×1 | hands | knife | 5 s | Craftsmanship 4 | 15 | 5. Iron | — |
| Soapstone stove `tools:soapstone_stove` | Soapstone stove ×1 | Soapstone ×24 | Workbench | — | 14 s | Craftsmanship 6 | 15 | 5. Iron | — |
| Flint spear `tools:flint_spear` | Flint spear ×1 | Branch ×2, Flint ×1, Cord ×1 | hands | — | 5 s | — | 2 | 1. Primitive tools | — |
| Bronze spear `tools:bronze_spear` | Bronze spear ×1 | Bronze ingot ×1, Planks ×1 | Workbench | — | 5 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron spear `tools:iron_spear` | Iron spear ×1 | Iron ingot ×1, Planks ×1 | Anvil | — | 5 s | Smithing 7 | 14 | 5. Iron | — |
| Spinning wheel `tools:spinning_wheel` | Spinning wheel ×1 | Planks ×4, Branch ×4, Cord ×2 | Workbench | — | 10 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Poncho `animals:poncho` | Poncho ×1 | Wool yarn ×8 | Workbench | bone needle (wear 2) | 12 s | — | 4 | 1. Primitive tools | — |
| Wool sweater `animals:wool_sweater` | Wool sweater ×1 | Wool yarn ×10 | Workbench | bone needle (wear 2) | 14 s | Craftsmanship 2 | 4 | 1. Primitive tools | — |
| Knitted hat `animals:wool_hat` | Knitted hat ×1 | Wool yarn ×4 | Workbench | bone needle (wear 1) | 6 s | — | 4 | 1. Primitive tools | — |
| Wool scarf `animals:wool_scarf` | Wool scarf ×1 | Wool yarn ×4 | Workbench | bone needle (wear 1) | 6 s | — | 4 | 1. Primitive tools | — |
| Down shawl `animals:down_shawl` | Down shawl ×1 | Goat down ×9 | Workbench | bone needle (wear 2) | 14 s | Craftsmanship 3 | 4 | 1. Primitive tools | — |
| Felt boots `animals:felt_boots` | Felt boots ×1 | Sheep's wool ×10 | Workbench | — | 12 s | Craftsmanship 2 | 3 | 1. Primitive tools | — |
| Stone statue `tools:stone_statue` | Stone statue ×1 | Cut stone ×12 | Workbench | pickaxe | 20 s | Digging 9 | 4 | 1. Primitive tools | — |
| Sulphur torch `tools:sulfur_torch` | Sulphur torch ×1 | Branch ×1, Cloth ×1, Sulphur ×1 | hands | — | 3 s | Craftsmanship 3 | 15 | 5. Iron | — |
| Sulphur lantern `tools:sulfur_lantern` | Sulphur lantern ×1 | Glass ×2, Copper ingot ×1, Sulphur ×1 | Workbench | — | 8 s | Craftsmanship 4 | 15 | 5. Iron | — |
| Sundial `tools:sundial` | Sundial ×1 | Cut stone ×3, Copper ingot ×1 | Workbench | — | 10 s | Digging 4 | 7 | 3. Pottery and early metalworking | — |
| Wooden sword `tools:wooden_sword` | Wooden sword ×1 | Branch ×2, Cord ×1 | hands | — | 5 s | — | 2 | 1. Primitive tools | — |
| Stone sword `tools:stone_sword` | Stone sword ×1 | Flint ×2, Branch ×1, Cord ×1 | Workbench | — | 5 s | — | 3 | 1. Primitive tools | — |
| Copper sword `tools:copper_sword` | Copper sword ×1 | Copper ingot ×2, Planks ×1 | Workbench | — | 6 s | Smithing 3 | 7 | 3. Pottery and early metalworking | — |
| Bronze sword `tools:bronze_sword` | Bronze sword ×1 | Bronze ingot ×2, Planks ×1 | Workbench | — | 6 s | Smithing 5 | 10 | 4. Bronze | — |
| Iron sword `tools:iron_sword` | Iron sword ×1 | Iron ingot ×2, Planks ×1 | Anvil | — | 6 s | Smithing 7 | 14 | 5. Iron | — |
| Steel sword `tools:steel_sword` | Steel sword ×1 | Steel ingot ×2, Planks ×1 | Anvil | — | 6 s | Smithing 9 | 14 | 6. Steel | — |
| Candlestick `tools:table_candle` | Candlestick ×1 | Iron ingot ×1, Tallow candle ×1 | Anvil | — | 4 s | Smithing 8 | 14 | 5. Iron | — |
| Bouquet `plants:bouquet` | Bouquet ×1 | Wild flowers ×5, Fiber ×1 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Wreath of wild flowers `plants:wild_wreath` | Wreath of wild flowers ×1 | Wild flowers ×6, Fiber ×1 | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Vase with a bouquet `plants:table_vase_from_bouquet` | Vase of flowers ×1 | Clay pot ×1, Bouquet ×1 | hands | — | 2 s | Forage 1 | 8 | 3. Pottery and early metalworking | Vase of flowers `plants:table_vase` |
| Bread in a bowl `plants:table_bread` | Bread in a bowl ×1 | Planks ×1, Flatbread ×2 | Workbench | — | 3 s | Craftsmanship 4 | 5 | 3. Pottery and early metalworking | — |
| Flatbread with roe `animals:roe_flatbread` | Flatbread with roe ×1 | Flatbread ×1, Salted roe ×1 | hands | — | 2 s | Cook 3 | 5 | 3. Pottery and early metalworking | — |
| Bait (from red roe) `animals:bait_from_salmon_roe` | Bait ×8 | Red roe ×1 | hands | — | 2 s | — | 4 | 1. Primitive tools | Bait `tools:bait`, Bait (from a mussel) `animals:bait_from_mussel` |
| Flower wreath `plants:flower_wreath` | Flower wreath ×1 | Evening primrose flowers ×6, Fiber ×1 | hands | — | 4 s | — | 1 | 0. Survival without tools | — |
| Framed flower `plants:flower_frame` | Framed flower ×1 | Evening primrose flowers ×1, Planks ×1 | Workbench | — | 3 s | Forage 3 | 5 | 1. Primitive tools | — |
| Vase of flowers `plants:table_vase` | Vase of flowers ×1 | Clay pot ×1, Evening primrose flowers ×2 | hands | — | 2 s | Forage 3 | 8 | 3. Pottery and early metalworking | Vase with a bouquet `plants:table_vase_from_bouquet` |
| Hanging basket of wild flowers `plants:hanging_basket` | Hanging basket of wild flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Wild flowers ×6 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of yellow flowers `plants:hanging_basket_yellow` | Hanging basket of yellow flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Yellow flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of white flowers `plants:hanging_basket_white` | Hanging basket of white flowers ×1 | Branch ×6, Moss ×3, Cord ×2, White flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of red flowers `plants:hanging_basket_red` | Hanging basket of red flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Red flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of pink flowers `plants:hanging_basket_pink` | Hanging basket of pink flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Pink flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of orange flowers `plants:hanging_basket_orange` | Hanging basket of orange flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Orange flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of violet flowers `plants:hanging_basket_violet` | Hanging basket of violet flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Violet flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hanging basket of blue flowers `plants:hanging_basket_blue` | Hanging basket of blue flowers ×1 | Branch ×6, Moss ×3, Cord ×2, Blue flower seeds ×4 | hands | — | 8 s | Forage 9 | 2 | 1. Primitive tools | — |
| Hand quern `plants:quern` | Hand quern ×1 | Cut stone ×2, Planks ×1, Branch ×1 | Workbench | — | 8 s | Craftsmanship 1 | 5 | 1. Primitive tools | — |
| Tar torch `tools:tar_torch` | Tar torch ×1 | Branch ×1, Cloth ×1, Tar ×1 | hands | — | 3 s | Craftsmanship 2 | 9 | 3. Pottery and early metalworking | — |
| Tarred cloak `tools:tarred_cloak` | Tarred cloak ×1 | Cloth ×3, Tar ×2, Cord ×1 | Workbench | bone needle (wear 2) | 12 s | Craftsmanship 4 | 9 | 3. Pottery and early metalworking | — |
| Hide tent `tools:hide_tent` | Hide tent ×1 | Hide ×3, Cord ×2, Branch ×3 | hands | — | 12 s | Craftsmanship 2 | 2 | 1. Primitive tools | — |
| Canvas tent `tools:tent` | Canvas tent ×1 | Cloth ×4, Cord ×2, Branch ×3 | hands | bone needle (wear 2) | 14 s | Craftsmanship 3 | 7 | 2. Wood, bone and leather | — |
| Straw target `tools:straw_target` | Straw target ×1 | Fiber ×12, Cord ×2, Planks ×2 | Workbench | — | 10 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Straw dummy `tools:straw_dummy` | Straw dummy ×1 | Log ×2, Fiber ×10, Cord ×2 | Workbench | — | 10 s | Craftsmanship 2 | 4 | 1. Primitive tools | — |
| Watering can `tools:watering_can` | Watering can ×1 | Planks ×3, Cord ×1 | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Copper watering can `tools:copper_watering_can` | Copper watering can ×1 | Copper ingot ×2 | Workbench | — | 5 s | Smithing 4 | 7 | 3. Pottery and early metalworking | — |
| Iron watering can `tools:iron_watering_can` | Iron watering can ×1 | Iron ingot ×2 | Anvil | — | 5 s | Smithing 8 | 14 | 5. Iron | — |
| Waterskin `tools:waterskin` | Waterskin ×1 | Leather ×1, Cord ×1 | hands | bone needle (wear 1) | 6 s | Craftsmanship 1 | 5 | 2. Wood, bone and leather | — |
| Nest `animals:nest` | Nest ×1 | Planks ×1, Fiber ×4 | hands | — | 6 s | — | 5 | 1. Primitive tools | — |
| Wicker coop `animals:coop_hut` | Wicker coop ×1 | Branch ×14, Fiber ×10 | hands | — | 14 s | — | 1 | 0. Survival without tools | — |
| Plank coop `animals:coop_house` | Plank coop ×1 | Planks ×14, Fiber ×8, Cord ×2 | Workbench | — | 18 s | Building 2 | 5 | 1. Primitive tools | — |
| Raw meat (butcher an ostrich) `animals:raw_meat_from_ostrich_carcass` | Raw meat ×5; by-product: Feather ×8; by-product: Hide ×1; by-product: Bone ×2; by-product: Fat ×1 | Ostrich's body ×1 | hands | knife (wear 2) | 10 s | — | 3 | 1. Primitive tools | Raw meat (butcher a small carcass) `animals:raw_meat_from_small_carcass`, Raw meat (butcher a carcass) `animals:raw_meat_from_carcass`, Raw meat (butcher a bear) `animals:raw_meat_from_bear_carcass`, Raw meat (butcher a goose) `animals:raw_meat_from_goose_carcass`, Raw meat (butcher a moose) `animals:raw_meat_from_moose_carcass`, Raw meat (butcher a pig) `animals:raw_meat_from_pig_carcass` |
| Bait (from a mussel) `animals:bait_from_mussel` | Bait ×4; by-product: Pearl ×1 (4%) | Pearl mussel ×1 | hands | knife | 2 s | — | 3 | 1. Primitive tools | Bait `tools:bait`, Bait (from red roe) `animals:bait_from_salmon_roe` |
| Pearl necklace `animals:pearl_necklace` | Pearl necklace ×1 | Pearl ×6, Cord ×1 | hands | knife | 6 s | Craftsmanship 5 | 3 | 1. Primitive tools | — |
| Pearl ring `animals:pearl_ring` | Pearl ring ×1 | Pearl ×1, Silver ingot ×1 | Anvil | — | 6 s | Smithing 8 | 14 | 5. Iron | — |
| Log hive `plants:log_hive` | Log hive ×1 | Log ×1, Planks ×1, Cord ×1 | hands | axe (wear 2) | 14 s | Craftsmanship 3 | 5 | 1. Primitive tools | — |
| Frame hive `plants:frame_hive` | Frame hive ×1 | Planks ×8, Branch ×2, Cord ×1 | Workbench | — | 16 s | Building 2 | 5 | 1. Primitive tools | — |
| Smoker `plants:smoker` | Smoker ×1 | Clay pot ×1, Fiber ×3, Branch ×1 | hands | — | 4 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Wax candle `plants:wax_candle` | Wax candle ×1 | Beeswax ×1, Fiber ×1 | hands | — | 3 s | Craftsmanship 2 | 7 | 1. Primitive tools | — |
| Ambergris incense `animals:incense` | Ambergris incense ×3 | Ambergris ×1, Beeswax ×2 | hands | — | 4 s | Craftsmanship 3 | 7 | 1. Primitive tools | — |
| Ambergris perfume `animals:ambergris_perfume` | Ambergris perfume ×3 | Ambergris ×1, Fat ×1, Wild flowers ×3 | hands | — | 4 s | Craftsmanship 3 | 4 | 1. Primitive tools | — |
| Cocoa beans `plants:cocoa_beans` | Cocoa beans ×3 | Cocoa pod ×1 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Churn `animals:churn` | Churn ×1 | Planks ×4, Branch ×1, Cord ×2 | Workbench | — | 10 s | Cook 2 | 5 | 1. Primitive tools | — |
| Cheese press `animals:cheese_press` | Cheese press ×1 | Planks ×6, Stone ×2, Cord ×1 | Workbench | — | 14 s | Cook 4 | 5 | 1. Primitive tools | — |
| Dye vat `plants:dye_vat` | Dye vat ×1; by-product: Waterskin ×1 | Planks ×6, Cord ×2, Waterskin with water ×1 | Workbench | — | 8 s | Craftsmanship 3 | 6 | 2. Wood, bone and leather | — |
| Fermenting barrel `plants:fermenting_barrel` | Fermenting barrel ×1 | Planks ×6, Branch ×4, Cord ×2 | Workbench | — | 12 s | Craftsmanship 2 | 5 | 1. Primitive tools | — |
| Grape trellis `plants:grape_trellis` | Grape trellis ×1 | Planks ×4, Branch ×4, Cord ×2 | Workbench | — | 8 s | Farm 5 | 5 | 1. Primitive tools | — |
| Grape lattice `plants:grape_lattice` | Grape lattice ×1 | Branch ×8, Planks ×2, Cord ×2 | Workbench | — | 8 s | Farm 5 | 5 | 1. Primitive tools | — |
| Grape arbour `plants:grape_arbour` | Grape arbour ×1 | Planks ×14, Branch ×8, Cord ×6 | Workbench | — | 16 s | Farm 8 | 5 | 1. Primitive tools | — |
| Shrub hedge `plants:shrub_hedge` | Shrub hedge ×4 | Bush ×2, Compost ×1 | hands | — | 6 s | Farm 7 | 7 | 1. Primitive tools | — |
| Juniper hedge `plants:juniper_hedge` | Juniper hedge ×4 | Juniper bush ×2, Compost ×1 | hands | — | 6 s | Farm 7 | 7 | 1. Primitive tools | — |
| Rosehip hedge `plants:rosehip_hedge` | Rosehip hedge ×4 | Rose hip bush ×2, Compost ×1 | hands | — | 6 s | Farm 7 | 7 | 1. Primitive tools | — |
| Wooden tub for a tree `plants:fruit_tub` | Wooden tub for a tree ×1 | Planks ×8, Iron ingot ×1, Compost ×2 | Workbench | — | 12 s | Farm 9 | 13 | 5. Iron | — |
| Plank box for a tree `plants:fruit_tub_box` | Plank box for a tree ×1 | Planks ×10, Tar ×1, Compost ×2 | Workbench | — | 10 s | Farm 9 | 9 | 3. Pottery and early metalworking | — |
| Crayfish trap `tools:crayfish_trap` | Crayfish trap ×1 | Branch ×6, Cord ×3 | hands | — | 8 s | Fishing 3 | 2 | 1. Primitive tools | — |
| Well `tools:well` | Well ×1 | Stone ×16, Log ×2, Planks ×6, Cord ×3 | Workbench | — | 16 s | Digging 2 | 5 | 1. Primitive tools | — |
| Bucket `tools:bucket` | Bucket ×1 | Planks ×3, Cord ×1 | Workbench | — | 5 s | — | 5 | 1. Primitive tools | — |
| Wind chime `tools:wind_chime` | Wind chime ×1 | Copper ingot ×1, Planks ×2, Cord ×1 | Workbench | — | 8 s | Craftsmanship 3 | 7 | 3. Pottery and early metalworking | Wind chime of shells `tools:wind_chime_from_seashell` |
| Wind chime of shells `tools:wind_chime_from_seashell` | Wind chime ×1 | Seashell ×6, Driftwood ×2, Cord ×1 | hands | — | 6 s | Craftsmanship 3 | 2 | 1. Primitive tools | Wind chime `tools:wind_chime` |
| Window `tools:window` | Window ×1 | Planks ×1, Glass ×2 | Workbench | — | 4 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 1×2 `tools:window_1x2` | Window 1×2 ×1 | Planks ×2, Glass ×4 | Workbench | — | 5 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 2×1 `tools:window_2x1` | Window 2×1 ×1 | Planks ×2, Glass ×4 | Workbench | — | 5 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 2×2 `tools:window_2x2` | Window 2×2 ×1 | Planks ×3, Glass ×8 | Workbench | — | 7 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Window 3×2 `tools:window_3x2` | Window 3×2 ×1 | Planks ×4, Glass ×12 | Workbench | — | 9 s | Building 3 | 7 | 3. Pottery and early metalworking | — |
| Little rug `tools:rug_mat` | Little rug ×1 | Cloth ×1 | Loom | — | 4 s | Craftsmanship 1 | 7 | 2. Wood, bone and leather | — |
| Wide rug `tools:rug_wide` | Wide rug ×1 | Cloth ×3 | Loom | — | 6 s | Craftsmanship 6 | 7 | 2. Wood, bone and leather | — |
| Large rug `tools:rug_large` | Large rug ×1 | Cloth ×6 | Loom | — | 9 s | Craftsmanship 8 | 7 | 2. Wood, bone and leather | — |
| Runner rug `tools:rug_runner` | Runner rug ×1 | Cloth ×2 | Loom | — | 5 s | Craftsmanship 4 | 7 | 2. Wood, bone and leather | — |
| Zip line post `tools:zip_post` | Zip line post ×1 | Log ×2, Stone ×6, Cord ×2 | Workbench | — | 10 s | Craftsmanship 3 | 4 | 1. Primitive tools | — |
| Zip line trestle `tools:zip_trestle` | Zip line trestle ×1 | Log ×3, Cord ×4 | Workbench | — | 10 s | Craftsmanship 3 | 4 | 1. Primitive tools | — |
| Zip line gate `tools:zip_gate` | Zip line gate ×1 | Log ×3, Planks ×4, Cord ×3 | Workbench | — | 14 s | Craftsmanship 4 | 5 | 1. Primitive tools | — |
| Zip line rope `tools:zip_rope` | Zip line rope ×1 | Copper ingot ×1, Planks ×1, Cord ×16 | Workbench | — | 14 s | Craftsmanship 4 | 7 | 3. Pottery and early metalworking | — |

## Refining (`refine`)

| Recipe | Makes | Uses up | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|
| Cord `materials:cord` | Cord ×1 | Fiber ×3 | hands | — | 2 s | — | 1 | 0. Survival without tools | — |
| Log wall `materials:log_wall` | Log wall ×2 | Log ×1 | hands | axe | 3 s | Chopping 1 | 4 | 1. Primitive tools | — |
| Red roe (cut up a salmon with roe) `animals:salmon_roe` | Red roe ×2; by-product: Salmon ×1 | Salmon with roe (any) ×1 | hands | knife | 3 s | — | 3 | 1. Primitive tools | — |
| Cut basalt `materials:cut_basalt` | Cut basalt ×1 | Basalt ×2 | Workbench | pickaxe | 4 s | Digging 1 | 15 | 5. Iron | — |
| Cut stone `materials:cut_stone` | Cut stone ×1 | Stone ×2 | Workbench | pickaxe | 4 s | Digging 1 | 3 | 1. Primitive tools | — |
| Setts `materials:paving` | Setts ×2 | Cut stone ×1 | Workbench | pickaxe | 3 s | Building 2 | 4 | 1. Primitive tools | — |
| Whitewashed stone `materials:whitewash` | Whitewashed stone ×4 | Cut stone ×4, Chalk ×1 | Workbench | — | 4 s | Building 1 | 4 | 1. Primitive tools | — |
| Jerky `animals:jerky` | Jerky ×1 | Raw meat ×1 | Drying rack | — | 10 s | — | 4 | 2. Wood, bone and leather | — |
| Salted meat `animals:salted_meat` | Salted meat ×2 | Raw meat ×2, Salt ×1 | hands | — | 4 s | Cook 1 | 2 | 0. Survival without tools | Meat in vinegar `plants:salted_meat_from_raw_meat` |
| Salted fish `animals:salted_fish` | Salted fish ×2 | Salt ×1, Fish (any) ×2 | hands | — | 3 s | Cook 1 | 3 | 1. Primitive tools | Fish in vinegar `plants:salted_fish_from_vinegar` |
| Salted lard `animals:salted_lard` | Salted lard ×2 | Lard ×2, Salt ×1 | hands | — | 4 s | Cook 1 | 4 | 1. Primitive tools | — |
| Leather `materials:leather` | Leather ×1 | Hide ×1, Fat ×1 | Drying rack | — | 12 s | Craftsmanship 1 | 4 | 2. Wood, bone and leather | — |
| Paper `materials:paper` | Paper ×2 | Fiber ×4 | Drying rack | — | 8 s | Craftsmanship 1 | 4 | 2. Wood, bone and leather | — |
| Dried berries `plants:dried_berries` | Dried berries ×1 | Berries (any) ×3 | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | — |
| Dried mushrooms `plants:dried_mushrooms` | Dried mushrooms ×1 | Mushrooms (any) ×3 | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | — |
| Apple pastila `plants:pastila` | Pastila ×2 | Apple ×3 | Drying rack | — | 10 s | Cook 3 | 4 | 2. Wood, bone and leather | Berry pastila `plants:pastila_from_berries` |
| Berry pastila `plants:pastila_from_berries` | Pastila ×2 | Apple ×2, Berries (any) ×4 | Drying rack | — | 10 s | Cook 3 | 4 | 2. Wood, bone and leather | Apple pastila `plants:pastila` |
| Dried pears `plants:dried_pears` | Dried pears ×2 | Pear ×3 | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | — |
| Prunes `plants:prunes` | Prunes ×2 | Plums ×4 | Drying rack | — | 8 s | Cook 1 | 4 | 2. Wood, bone and leather | — |
| Puffball powder `plants:puffball_powder` | Puffball powder ×2 | Puffball ×1 | Drying rack | — | 8 s | Herbalism 4 | 4 | 2. Wood, bone and leather | — |
| Plank of driftwood `resources:planks_from_driftwood` | Planks ×1 | Driftwood ×1 | Workbench | axe | 2 s | — | 4 | 1. Primitive tools | Planks `tools:planks` |
| Dried seaweed `resources:dried_seaweed` | Dried seaweed ×1 | Seaweed ×2 | Drying rack | — | 6 s | Cook 1 | 4 | 2. Wood, bone and leather | — |
| Compost from rot `plants:compost_from_rot` | Compost ×2 | Rot ×4 | Compost bin | — | 30 s | Farm 2 | 6 | 1. Primitive tools | Compost from seaweed `plants:compost_from_seaweed`, Compost from grass `plants:compost_from_fiber`, Compost from manure `animals:compost_from_manure`, Compost from weeds `plants:compost_from_weeds` |
| Compost from seaweed `plants:compost_from_seaweed` | Compost ×1 | Seaweed ×3 | Compost bin | — | 30 s | Farm 2 | 6 | 1. Primitive tools | Compost from rot `plants:compost_from_rot`, Compost from grass `plants:compost_from_fiber`, Compost from manure `animals:compost_from_manure`, Compost from weeds `plants:compost_from_weeds` |
| Compost from grass `plants:compost_from_fiber` | Compost ×1 | Fiber ×10 | Compost bin | — | 40 s | Farm 2 | 6 | 1. Primitive tools | Compost from rot `plants:compost_from_rot`, Compost from seaweed `plants:compost_from_seaweed`, Compost from manure `animals:compost_from_manure`, Compost from weeds `plants:compost_from_weeds` |
| Compost from manure `animals:compost_from_manure` | Compost ×2 | Manure ×2, Fiber ×4 | Compost bin | — | 30 s | Farm 2 | 6 | 1. Primitive tools | Compost from rot `plants:compost_from_rot`, Compost from seaweed `plants:compost_from_seaweed`, Compost from grass `plants:compost_from_fiber`, Compost from weeds `plants:compost_from_weeds` |
| Compost from weeds `plants:compost_from_weeds` | Compost ×1 | Weeds ×4 | Compost bin | — | 30 s | Farm 2 | 6 | 1. Primitive tools | Compost from rot `plants:compost_from_rot`, Compost from seaweed `plants:compost_from_seaweed`, Compost from grass `plants:compost_from_fiber`, Compost from manure `animals:compost_from_manure` |
| Berry ice `tools:berry_ice` | Berry ice ×1 | Ice ×1, Berries (any) ×3 | hands | — | 3 s | Cook 2 | 3 | 1. Primitive tools | — |
| Coarse cloth `tools:cloth_from_cord` | Cloth ×1 | Cord ×4 | Loom | — | 6 s | Craftsmanship 1 | 6 | 2. Wood, bone and leather | Cloth from yarn `animals:cloth_from_wool_yarn`, Linen cloth `plants:cloth` |
| Small mosaic tile `tools:mosaic_small` | Small mosaic tile ×4 | Cut stone ×1 | Workbench | pickaxe | 4 s | Digging 6 | 4 | 1. Primitive tools | — |
| Mosaic tile `tools:mosaic` | Mosaic tile ×1 | Cut stone ×1 | Workbench | pickaxe | 4 s | Digging 6 | 4 | 1. Primitive tools | — |
| Large mosaic tile `tools:mosaic_large` | Large mosaic tile ×1 | Cut stone ×4 | Workbench | pickaxe | 10 s | Digging 6 | 4 | 1. Primitive tools | — |
| White pebbles `tools:white_pebbles` | White pebbles ×8 | Chalk ×1 | Workbench | pickaxe | 3 s | Digging 6 | 3 | 1. Primitive tools | — |
| Grey pebbles `tools:grey_pebbles` | Grey pebbles ×8 | Stone ×1 | Workbench | pickaxe | 3 s | Digging 6 | 3 | 1. Primitive tools | — |
| Black pebbles `tools:black_pebbles` | Black pebbles ×8 | Basalt ×1 | Workbench | pickaxe | 3 s | Digging 6 | 15 | 5. Iron | Black pebbles `materials:black_pebbles_from_roof_slate` |
| Red pebbles `tools:red_pebbles` | Red pebbles ×8 | Brick ×1 | Workbench | pickaxe | 3 s | Digging 6 | 5 | 3. Pottery and early metalworking | — |
| Yellow pebbles `tools:yellow_pebbles` | Yellow pebbles ×8 | Ochre ×1 | Workbench | pickaxe | 3 s | Digging 6 | 3 | 1. Primitive tools | — |
| Teal pebbles `tools:teal_pebbles` | Teal pebbles ×8 | Turquoise ×1 | Workbench | pickaxe | 3 s | Digging 6 | 15 | 5. Iron | — |
| Green pebbles `tools:green_pebbles` | Green pebbles ×8 | Soapstone ×1 | Workbench | pickaxe | 3 s | Digging 6 | 15 | 5. Iron | — |
| Violet pebbles `tools:violet_pebbles` | Violet pebbles ×8 | Amethyst ×1 | Workbench | pickaxe | 3 s | Digging 6 | 15 | 5. Iron | — |
| Planks `tools:planks` | Planks ×2 | Log ×1 | Workbench | axe | 3 s | — | 4 | 1. Primitive tools | Plank of driftwood `resources:planks_from_driftwood` |
| Deck boards `tools:boardwalk` | Deck boards ×2 | Planks ×1 | Workbench | axe | 2 s | Building 1 | 5 | 1. Primitive tools | — |
| Red planks `tools:mahogany_planks` | Red planks ×2 | Mahogany log ×1 | Workbench | axe | 3 s | — | 15 | 5. Iron | — |
| Herringbone parquet `materials:parquet` | Herringbone parquet ×2 | Planks ×1, Red planks ×1 | Workbench | axe | 4 s | Chopping 5 | 16 | 5. Iron | — |
| Stepped parquet `materials:parquet_steps` | Stepped parquet ×2 | Planks ×1, Red planks ×1 | Workbench | axe | 4 s | Chopping 5 | 16 | 5. Iron | — |
| Slanting parquet `materials:parquet_rows` | Slanting parquet ×2 | Planks ×1, Red planks ×1 | Workbench | axe | 4 s | Chopping 5 | 16 | 5. Iron | — |
| Rubber `tools:rubber` | Rubber ×1 | Rubber tree sap ×2 | Campfire (or Fireplace) | — | 4 s | — | 4 | 1. Primitive tools | — |
| Wool yarn `animals:wool_yarn` | Wool yarn ×1 | Wool (any) ×3 | hands | — | 3 s | — | 1 | 0. Survival without tools | Wool yarn on the spinning wheel `animals:wool_yarn_from_wool` |
| Wool yarn on the spinning wheel `animals:wool_yarn_from_wool` | Wool yarn ×1 | Wool (any) ×2 | Spinning wheel | — | 2 s | — | 6 | 2. Wood, bone and leather | Wool yarn `animals:wool_yarn` |
| Cloth from yarn `animals:cloth_from_wool_yarn` | Cloth ×2 | Wool yarn ×4 | Loom | — | 6 s | Craftsmanship 1 | 6 | 2. Wood, bone and leather | Coarse cloth `tools:cloth_from_cord`, Linen cloth `plants:cloth` |
| Linen thread `plants:linen_thread` | Linen thread ×1 | Flax stems ×3 | hands | — | 3 s | — | 1 | 0. Survival without tools | Linen thread on the spinning wheel `plants:linen_thread_from_flax_stalks`, Thread (of silk) `animals:linen_thread_from_spider_silk` |
| Linen thread on the spinning wheel `plants:linen_thread_from_flax_stalks` | Linen thread ×1 | Flax stems ×2 | Spinning wheel | — | 2 s | — | 6 | 2. Wood, bone and leather | Linen thread `plants:linen_thread`, Thread (of silk) `animals:linen_thread_from_spider_silk` |
| Linen cloth `plants:cloth` | Cloth ×2 | Linen thread ×4 | Loom | — | 6 s | Craftsmanship 1 | 6 | 2. Wood, bone and leather | Coarse cloth `tools:cloth_from_cord`, Cloth from yarn `animals:cloth_from_wool_yarn` |
| Thread (of silk) `animals:linen_thread_from_spider_silk` | Linen thread ×1 | Spider's silk ×2 | hands | — | 2 s | — | 1 | 0. Survival without tools | Linen thread `plants:linen_thread`, Linen thread on the spinning wheel `plants:linen_thread_from_flax_stalks` |
| Flour `plants:flour` | Flour ×1 | Seed ×4 | hands | — | 4 s | — | 1 | 0. Survival without tools | Flour on the quern `plants:flour_from_grain`, Acorn flour `plants:flour_from_roasted_acorns` |
| Salted roe `animals:salted_roe` | Salted roe ×2 | Red roe ×2, Salt ×1 | hands | — | 3 s | Cook 1 | 4 | 1. Primitive tools | — |
| Flour on the quern `plants:flour_from_grain` | Flour ×2 | Seed ×4 | Hand quern | — | 2 s | — | 6 | 1. Primitive tools | Flour `plants:flour`, Acorn flour `plants:flour_from_roasted_acorns` |
| Acorn flour `plants:flour_from_roasted_acorns` | Flour ×1 | Roasted acorns ×3 | Hand quern | — | 2 s | — | 9 | 3. Pottery and early metalworking | Flour `plants:flour`, Flour on the quern `plants:flour_from_grain` |
| Sunflower oil `plants:sunflower_oil` | Sunflower oil ×1 | Sunflower seeds ×10 | Hand quern | — | 4 s | Cook 2 | 6 | 1. Primitive tools | — |
| Honey and wax `plants:honey_from_honeycomb` | Honey ×2; by-product: Beeswax ×1 | Honeycomb ×1 | hands | — | 3 s | Cook 1 | 6 | 1. Primitive tools | — |
| Mead wort `plants:mead_wort` | Mead wort ×2; by-product: Waterskin ×1 | Honey ×2, Waterskin with water ×1 | hands | — | 3 s | Cook 5 | 7 | 2. Wood, bone and leather | — |
| Butter `animals:butter` | Butter ×1 | Milk ×2 | Churn | — | 6 s | Cook 2 | 6 | 1. Primitive tools | Butter from sour milk `animals:butter_from_sour_milk` |
| Butter from sour milk `animals:butter_from_sour_milk` | Butter ×1 | Sour milk ×2 | Churn | — | 6 s | Cook 2 | 6 | 1. Primitive tools | Butter `animals:butter` |
| Slate `materials:roof_slate` | Slate ×1 | Stone ×1 | Workbench | pickaxe | 4 s | Digging 1 | 3 | 1. Primitive tools | — |
| Black pebbles `materials:black_pebbles_from_roof_slate` | Black pebbles ×8 | Slate ×1 | Workbench | pickaxe | 3 s | Digging 6 | 4 | 1. Primitive tools | Black pebbles `tools:black_pebbles` |
| Kvass wort `plants:kvass_wort` | Kvass wort ×2; by-product: Waterskin ×1 | Flatbread ×2, Waterskin with water ×1 | hands | — | 4 s | Cook 3 | 6 | 3. Pottery and early metalworking | — |
| Turnip in brine `plants:brined_turnip` | Turnip in brine ×3 | Turnip ×3, Salt ×1 | hands | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Carrot in brine `plants:brined_carrot` | Carrot in brine ×3 | Carrot ×3, Salt ×1 | hands | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Cabbage in brine `plants:brined_cabbage` | Cabbage in brine ×3 | Cabbage ×1, Salt ×1 | hands | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Beet in brine `plants:brined_beet` | Beet in brine ×3 | Beet ×3, Salt ×1 | hands | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Apple juice `plants:apple_juice` | Apple juice ×2 | Apple ×4 | hands | — | 4 s | Cook 4 | 1 | 0. Survival without tools | — |
| Pickled mushrooms `plants:pickled_mushrooms` | Pickled mushrooms ×4 | Vinegar ×1, Mushrooms (any) ×4 | hands | — | 4 s | Cook 4 | 6 | 1. Primitive tools | — |
| Raisins `plants:raisins` | Raisins ×1 | Grapes (any) ×3 | Drying rack | — | 8 s | Cook 3 | 4 | 2. Wood, bone and leather | — |
| Grape juice `plants:grape_juice` | Grape juice ×2 | Dark or pink grapes ×4 | hands | — | 4 s | Cook 5 | 1 | 0. Survival without tools | — |
| White grape juice `plants:white_grape_juice` | White grape juice ×2 | White grapes ×4 | hands | — | 4 s | Cook 5 | 6 | 1. Primitive tools | — |
| Dried thyme `plants:dried_thyme` | Dried thyme ×1 | Thyme sprigs ×3 | Drying rack | — | 6 s | Herbalism 1 | 4 | 2. Wood, bone and leather | — |
| Dried mint `plants:dried_mint` | Dried mint ×1 | Mint sprigs ×3 | Drying rack | — | 6 s | Herbalism 1 | 4 | 2. Wood, bone and leather | — |
| Dried fireweed `plants:dried_fireweed` | Dried fireweed ×1 | Fireweed leaves ×3 | Drying rack | — | 6 s | Herbalism 1 | 4 | 2. Wood, bone and leather | — |
| Meat in vinegar `plants:salted_meat_from_raw_meat` | Salted meat ×2 | Raw meat ×2, Vinegar ×1 | hands | — | 4 s | Cook 4 | 6 | 1. Primitive tools | Salted meat `animals:salted_meat` |
| Fish in vinegar `plants:salted_fish_from_vinegar` | Salted fish ×2 | Vinegar ×1, Fish (any) ×2 | hands | — | 3 s | Cook 4 | 6 | 1. Primitive tools | Salted fish `animals:salted_fish` |
| Lemonade `plants:lemonade` | Lemonade ×2; by-product: Waterskin ×1 | Lemon ×3, Honey ×1, Waterskin with water ×1 | hands | — | 4 s | Cook 5 | 7 | 2. Wood, bone and leather | — |

## Smelting and firing (`smelt`)

| Recipe | Makes | Uses up | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|
| Copper ingot `tools:copper_bar` | Copper ingot ×1 | Copper ore ×2, Charcoal ×1 | Forge | — | 6 s | — | 6 | 3. Pottery and early metalworking | — |
| Glass `materials:glass` | Glass ×1 | Sand ×2, Charcoal ×1 | Forge | — | 6 s | Smithing 1 | 6 | 3. Pottery and early metalworking | — |
| Bloom `materials:iron_bloom` | Bloom ×1 | Iron ore ×2, Charcoal ×1 | Bloomery | — | 10 s | Smithing 6 | 11 | 5. Iron | — |
| Iron ingot `materials:iron_bar` | Iron ingot ×2 | Bloom ×1, Charcoal ×1 | Forge | — | 6 s | Smithing 7 | 12 | 5. Iron | — |
| Steel ingot `materials:steel_bar` | Steel ingot ×1 | Iron ingot ×1, Charcoal ×1 | Bloomery | crucible | 12 s | Smithing 9 | 13 | 5. Iron | — |
| Tin ingot `materials:tin_bar` | Tin ingot ×1 | Tin ore ×2, Charcoal ×1 | Forge | — | 6 s | Smithing 1 | 8 | 3. Pottery and early metalworking | — |
| Glass bottle `resources:glass_bottle` | Glass bottle ×1 | Glass ×2 | Forge | — | 6 s | Smithing 1 | 7 | 3. Pottery and early metalworking | — |
| Gold ingot `materials:gold_bar` | Gold ingot ×1 | Gold ore ×2, Charcoal ×1 | Forge | — | 8 s | Smithing 2 | 11 | 4. Bronze | Gold bar from grains `tools:gold_bar_from_gold_grain` |
| Platinum ingot `materials:platinum_bar` | Platinum ingot ×1 | Platinum ore ×3, Charcoal ×2 | Forge | — | 12 s | Smithing 4 | 11 | 4. Bronze | — |
| Silver ingot `materials:silver_bar` | Silver ingot ×1 | Silver ore ×2, Charcoal ×1 | Forge | — | 7 s | Smithing 2 | 11 | 4. Bronze | — |
| Gold bar from grains `tools:gold_bar_from_gold_grain` | Gold ingot ×1 | Grains of gold ×6, Charcoal ×1 | Forge | — | 8 s | Smithing 2 | 6 | 3. Pottery and early metalworking | Gold ingot `materials:gold_bar` |
| Brick `tools:brick` | Brick ×1 | Clay ×1 | Kiln | — | 4 s | Craftsmanship 2 | 4 | 3. Pottery and early metalworking | — |
| Charcoal `tools:charcoal` | Charcoal ×2 | Log ×1 | Kiln | — | 6 s | Chopping 1 | 4 | 3. Pottery and early metalworking | — |
| Tar `materials:tar` | Tar ×1; by-product: Charcoal ×1 (50%) | Log ×2 | Kiln | clay pot | 8 s | Chopping 3 | 8 | 3. Pottery and early metalworking | — |
| Clay pot `tools:pot` | Clay pot ×1 | Raw pot ×1 | Kiln | — | 6 s | Craftsmanship 2 | 7 | 3. Pottery and early metalworking | — |
| Crucible `materials:crucible` | Crucible ×1 | Raw crucible ×1 | Kiln | — | 8 s | Smithing 5 | 7 | 3. Pottery and early metalworking | — |
| Bronze ingot `materials:bronze_bar` | Bronze ingot ×3 | Copper ingot ×3, Tin ingot ×1, Charcoal ×1 | Forge | crucible | 8 s | Smithing 5 | 9 | 3. Pottery and early metalworking | — |
| Oil lamp `tools:oil_lamp_empty` | Empty oil lamp ×1 | Raw oil lamp ×1 | Kiln | — | 5 s | Craftsmanship 2 | 7 | 3. Pottery and early metalworking | — |
| Jug `tools:table_jug` | Jug ×1 | Raw pot ×2 | Kiln | — | 6 s | Craftsmanship 3 | 7 | 3. Pottery and early metalworking | — |
| Mugs `tools:table_cups` | Mugs ×1 | Raw pot ×1 | Kiln | — | 6 s | Craftsmanship 4 | 7 | 3. Pottery and early metalworking | — |
| Roof tiles `materials:roof_tiles` | Roof tiles ×1 | Clay ×1 | Kiln | — | 4 s | Building 2 | 4 | 3. Pottery and early metalworking | — |
| Green roof tiles `materials:roof_green` | Green roof tiles ×4 | Roof tiles ×4, Green dye ×1 | Kiln | — | 6 s | Building 2 | 9 | 3. Pottery and early metalworking | — |
| Clay tub for a tree `plants:fruit_tub_clay` | Clay tub for a tree ×1 | Clay ×12, Compost ×2 | Kiln | — | 12 s | Farm 9 | 7 | 3. Pottery and early metalworking | — |

## Cooking (`cook`)

| Recipe | Makes | Uses up | Station | Tools | Time | Opens at | Depth | Era | Alternatives |
|---|---|---|---|---|---|---|---|---|---|
| Roast mushrooms `plants:fried_mushrooms` | Roast mushrooms ×1 | Mushrooms (any) ×4 | Campfire (or Fireplace) | — | 4 s | — | 1 | 0. Survival without tools | — |
| Baked potato `plants:baked_potato` | Baked potato ×2 | Potato ×2 | Campfire (or Fireplace) | — | 4 s | — | 1 | 0. Survival without tools | — |
| Roasted acorns `plants:roasted_acorns` | Roasted acorns ×1 | Acorn ×6 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Roast fish `animals:roasted_fish` | Roast fish ×1 | Branch ×1, Fish (any) ×1 | Campfire (or Fireplace) | — | 3 s | — | 3 | 1. Primitive tools | — |
| Roast meat `animals:roasted_meat` | Roast meat ×1 | Raw meat ×1, Branch ×1 | Campfire (or Fireplace) | — | 4 s | — | 2 | 0. Survival without tools | — |
| Goose with apples `animals:goose_with_apples` | Goose with apples ×4; by-product: Goose down ×2 | Goose carcass ×1, Apple ×4 | Campfire (or Fireplace) | — | 12 s | Cook 9 | 1 | 0. Survival without tools | — |
| Smoked meat `animals:smoked_meat` | Smoked meat ×2 | Raw meat ×2 | Smokehouse | — | 20 s | Cook 3 | 6 | 1. Primitive tools | — |
| Smoked fish `animals:smoked_fish` | Smoked fish ×2 | Fish (any) ×2 | Smokehouse | — | 15 s | Cook 3 | 6 | 1. Primitive tools | — |
| Smoked lard `animals:smoked_lard` | Smoked lard ×2 | Lard ×2 | Smokehouse | — | 20 s | Cook 3 | 6 | 1. Primitive tools | — |
| Roast with truffle `animals:truffle_roast` | Roast with truffle ×2 | Raw meat ×3, Truffle ×1, Fat or butter ×1 | Campfire (or Fireplace) | clay pot | 10 s | Cook 8 | 8 | 3. Pottery and early metalworking | — |
| Bone glue `materials:bone_glue` | Bone glue ×1 | Bone ×3, Branch ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 8 | 8 | 3. Pottery and early metalworking | Sundew glue `plants:bone_glue_from_sundew` |
| Nettle salve `plants:nettle_salve` | Nettle salve ×1 | Nettle leaves ×4, Fat ×1 | Campfire (or Fireplace) | clay pot | 6 s | Herbalism 6 | 8 | 3. Pottery and early metalworking | — |
| Sundew glue `plants:bone_glue_from_sundew` | Bone glue ×1 | Sundew leaves ×6, Branch ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 8 | 8 | 3. Pottery and early metalworking | Bone glue `materials:bone_glue` |
| Baked pumpkin `plants:baked_pumpkin` | Baked pumpkin ×3 | Pumpkin ×1 | Campfire (or Fireplace) | — | 5 s | Cook 1 | 1 | 0. Survival without tools | — |
| Flatbread `plants:flatbread` | Flatbread ×1 | Flour ×2 | Kiln | — | 5 s | Cook 2 | 4 | 3. Pottery and early metalworking | — |
| Primrose tea `plants:primrose_tea` | Primrose tea ×1 | Evening primrose flowers ×4 | Campfire (or Fireplace) | clay pot | 3 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Poppy-seed roll `plants:poppy_bun` | Poppy-seed roll ×2 | Flour ×2, Poppy seeds ×3 | Kiln | — | 6 s | Cook 6 | 4 | 3. Pottery and early metalworking | — |
| Roasted seeds `plants:roasted_seeds` | Roasted seeds ×1 | Sunflower seeds ×8 | Campfire (or Fireplace) | — | 3 s | Cook 1 | 1 | 0. Survival without tools | — |
| Waterskin with water (boil sea water) `tools:waterskin_full_from_waterskin_sea` | Waterskin with water ×1 | Waterskin with sea water ×1 | Campfire (or Fireplace) | — | 6 s | — | 6 | 2. Wood, bone and leather | Waterskin with water (boil sea water in a pot) `tools:waterskin_full_from_pot`, Waterskin with water (melt snow in a pot) `tools:waterskin_full_from_snow` |
| Boiled egg `animals:boiled_egg` | Boiled egg ×3; by-product: Waterskin ×1 | Egg ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 4 s | — | 8 | 3. Pottery and early metalworking | — |
| Fried eggs `animals:fried_eggs` | Fried eggs ×1 | Egg ×2, Fat or butter ×1 | Campfire (or Fireplace) | clay pot | 3 s | — | 8 | 3. Pottery and early metalworking | Fried eggs (an ostrich's egg) `animals:fried_eggs_from_ostrich_egg` |
| Mushroom omelette `animals:omelette` | Mushroom omelette ×1 | Egg ×3, Mushrooms (any) ×2 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Omelette (an ostrich's egg) `animals:omelette_from_ostrich_egg` |
| Fried eggs (an ostrich's egg) `animals:fried_eggs_from_ostrich_egg` | Fried eggs ×4 | Ostrich's egg ×1, Fat or butter ×1 | Campfire (or Fireplace) | clay pot | 6 s | — | 8 | 3. Pottery and early metalworking | Fried eggs `animals:fried_eggs` |
| Omelette (an ostrich's egg) `animals:omelette_from_ostrich_egg` | Mushroom omelette ×3 | Ostrich's egg ×1, Mushrooms (any) ×4 | Campfire (or Fireplace) | clay pot | 8 s | Cook 2 | 8 | 3. Pottery and early metalworking | Mushroom omelette `animals:omelette` |
| Baked shellfish (clams) `animals:baked_clams_from_clam` | Baked shellfish ×1 | Clam ×3, Branch ×1 | Campfire (or Fireplace) | — | 3 s | — | 1 | 0. Survival without tools | Baked shellfish (mussels) `animals:baked_clams_from_mussel` |
| Baked shellfish (mussels) `animals:baked_clams_from_mussel` | Baked shellfish ×1; by-product: Pearl ×1 (12%) | Pearl mussel ×3, Branch ×1 | Campfire (or Fireplace) | — | 3 s | — | 1 | 0. Survival without tools | Baked shellfish (clams) `animals:baked_clams_from_clam` |
| Shellfish chowder (clams) `animals:clam_chowder_from_clam` | Shellfish chowder ×2; by-product: Waterskin ×1 | Clam ×4, Carrot ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Shellfish chowder (mussels) `animals:clam_chowder_from_mussel` |
| Shellfish chowder (mussels) `animals:clam_chowder_from_mussel` | Shellfish chowder ×2; by-product: Waterskin ×1; by-product: Pearl ×1 (15%) | Pearl mussel ×4, Carrot ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | Shellfish chowder (clams) `animals:clam_chowder_from_clam` |
| Meat stew `animals:meat_stew` | Meat stew ×2; by-product: Waterskin ×1 | Raw meat ×2, Turnip ×1, Carrot ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 2 | 8 | 3. Pottery and early metalworking | Meat stew `animals:meat_stew_from_onion` |
| Meat stew `animals:meat_stew_from_onion` | Meat stew ×2; by-product: Waterskin ×1 | Raw meat ×2, Onion ×1, Carrot ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 2 | 8 | 3. Pottery and early metalworking | Meat stew `animals:meat_stew` |
| Fish soup `animals:fish_soup` | Fish soup ×2; by-product: Waterskin ×1 | Carrot ×1, Waterskin with water ×1, Fish (any) ×2 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Blueberry jam `plants:blueberry_jam` | Blueberry jam ×1 | Blueberry ×3, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Raspberry jam `plants:raspberry_jam` | Raspberry jam ×1 | Raspberry ×3, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Currant jam `plants:currant_jam` | Currant jam ×1 | Currant ×3, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 6 | 8 | 3. Pottery and early metalworking | — |
| Cranberry jam `plants:cranberry_jam` | Cranberry jam ×1 | Honey ×1, Cranberries (any) ×3 | Campfire (or Fireplace) | clay pot | 4 s | Cook 7 | 8 | 3. Pottery and early metalworking | — |
| Rose hip jam `plants:rosehip_jam` | Rose hip jam ×1 | Honey ×1, Rose hips (any) ×3 | Campfire (or Fireplace) | clay pot | 4 s | Cook 8 | 8 | 3. Pottery and early metalworking | — |
| Rowan jam `plants:rowan_jam` | Rowan jam ×1 | Honey ×1, Rowan (any) ×3 | Campfire (or Fireplace) | clay pot | 4 s | Cook 7 | 8 | 3. Pottery and early metalworking | — |
| Cherry jam `plants:cherry_jam` | Cherry jam ×1 | Cherries ×3, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 6 | 8 | 3. Pottery and early metalworking | — |
| Apple jam `plants:apple_jam` | Apple jam ×1 | Apple ×2, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Pear jam `plants:pear_jam` | Pear jam ×1 | Pear ×2, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 7 | 8 | 3. Pottery and early metalworking | — |
| Plum jam `plants:plum_jam` | Plum jam ×1 | Plums ×4, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 6 | 8 | 3. Pottery and early metalworking | — |
| Honey gingerbread `plants:honey_gingerbread` | Honey gingerbread ×2 | Flour ×2, Honey ×1 | Kiln | — | 6 s | Cook 6 | 7 | 3. Pottery and early metalworking | — |
| Hot cocoa `plants:hot_cocoa` | Hot cocoa ×2; by-product: Waterskin ×1 | Cocoa beans ×2, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Chocolate `plants:chocolate` | Chocolate ×2 | Cocoa beans ×4, Honey ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 10 | 8 | 3. Pottery and early metalworking | — |
| Cottage cheese `animals:cottage_cheese` | Cottage cheese ×1 | Sour milk ×2 | Campfire (or Fireplace) | clay pot | 4 s | — | 8 | 3. Pottery and early metalworking | — |
| Young cheese `animals:young_cheese` | Young cheese ×2 | Milk ×4, Salt ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 4 | 8 | 3. Pottery and early metalworking | — |
| Milk porridge `animals:milk_porridge` | Milk porridge ×1 | Seed ×4, Milk ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Pancakes `animals:pancakes` | Pancakes ×1 | Flour ×2, Milk ×1, Egg ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 4 | 8 | 3. Pottery and early metalworking | — |
| Syrniki `animals:syrniki` | Syrniki ×1 | Cottage cheese ×1, Flour ×1, Egg ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 5 | 9 | 3. Pottery and early metalworking | — |
| Cheese flatbread `animals:cheese_flatbread` | Cheese flatbread ×1 | Flatbread ×1, Cheese ×1 | Campfire (or Fireplace) | — | 3 s | Cook 4 | 9 | 3. Pottery and early metalworking | — |
| Cocoa with milk `animals:milk_cocoa` | Cocoa with milk ×2 | Cocoa beans ×2, Milk ×2 | Campfire (or Fireplace) | clay pot | 4 s | Cook 6 | 8 | 3. Pottery and early metalworking | — |
| Black dye `plants:dye_black` | Black dye ×2; by-product: Waterskin ×1 | Charcoal ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Yellow dye `plants:dye_yellow` | Yellow dye ×2; by-product: Waterskin ×1 | Evening primrose flowers ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Pink dye `plants:dye_pink` | Pink dye ×2; by-product: Waterskin ×1 | Waterskin with water ×1, Cranberries (any) ×3 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 4 | 8 | 3. Pottery and early metalworking | Pink dye of raspberries `plants:dye_pink_from_raspberry` |
| Pink dye of raspberries `plants:dye_pink_from_raspberry` | Pink dye ×2; by-product: Waterskin ×1 | Raspberry ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 4 | 8 | 3. Pottery and early metalworking | Pink dye `plants:dye_pink` |
| Violet dye `plants:dye_violet` | Violet dye ×2; by-product: Waterskin ×1 | Blueberry ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 5 | 8 | 3. Pottery and early metalworking | — |
| Brown dye `plants:dye_brown` | Brown dye ×2; by-product: Waterskin ×1 | Acorn ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| White dye `plants:dye_white` | White dye ×2; by-product: Waterskin ×1 | Chalk ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Grey dye `plants:dye_grey` | Grey dye ×2; by-product: Waterskin ×1 | Ash ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Green dye `plants:dye_green` | Green dye ×2; by-product: Waterskin ×1 | Nettle leaves ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Ochre dye `plants:dye_ochre` | Ochre dye ×2; by-product: Waterskin ×1 | Ochre ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 4 | 8 | 3. Pottery and early metalworking | — |
| Red dye `plants:dye_red` | Red dye ×2; by-product: Waterskin ×1 | Madder root ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Blue dye `plants:dye_blue` | Blue dye ×2; by-product: Waterskin ×1 | Woad leaves ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 3 | 8 | 3. Pottery and early metalworking | — |
| Purple dye `plants:dye_purple` | Purple dye ×2; by-product: Waterskin ×1 | Murex snail ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 6 | 8 | 3. Pottery and early metalworking | — |
| Beer wort `plants:beer_wort` | Beer wort ×2; by-product: Waterskin ×1 | Seed ×8, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 4 | 8 | 3. Pottery and early metalworking | — |
| Thyme tea `plants:thyme_tea` | Thyme tea ×2; by-product: Waterskin ×1 | Dried thyme ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 4 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Mint tea `plants:mint_tea` | Mint tea ×2; by-product: Waterskin ×1 | Dried mint ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 4 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Fireweed tea `plants:fireweed_tea` | Fireweed tea ×2; by-product: Waterskin ×1 | Dried fireweed ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 4 s | Herbalism 2 | 8 | 3. Pottery and early metalworking | — |
| Herbal blend `plants:herbal_blend` | Herbal blend ×2; by-product: Waterskin ×1 | Dried thyme ×1, Dried mint ×1, Dried fireweed ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 5 s | Herbalism 8 | 8 | 3. Pottery and early metalworking | — |
| Healing balm `plants:healing_balm` | Healing balm ×1 | Nettle salve ×1, Dried thyme ×2, Moss ×2 | Campfire (or Fireplace) | clay pot | 8 s | Herbalism 10 | 9 | 3. Pottery and early metalworking | — |
| Golden root tea `plants:golden_root_tea` | Golden root tea ×2; by-product: Waterskin ×1 | Golden root ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 4 s | Herbalism 3 | 15 | 5. Iron | — |
| Cloudberry jam `plants:cloudberry_jam` | Cloudberry jam ×1 | Cloudberry ×3, Honey ×1 | Campfire (or Fireplace) | clay pot | 4 s | Cook 8 | 8 | 3. Pottery and early metalworking | — |
| Blue-green dye `plants:dye_teal` | Blue-green dye ×2; by-product: Waterskin ×1 | Copperwort ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 5 | 8 | 3. Pottery and early metalworking | — |
| Rust dye `plants:dye_rust` | Rust dye ×2; by-product: Waterskin ×1 | Rustwort ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 5 | 8 | 3. Pottery and early metalworking | — |
| Slate dye `plants:dye_slate` | Slate dye ×2; by-product: Waterskin ×1 | Tinwort ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 6 | 8 | 3. Pottery and early metalworking | — |
| Silver dye `plants:dye_silver` | Silver dye ×2; by-product: Waterskin ×1 | Silverweed ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 7 | 8 | 3. Pottery and early metalworking | — |
| Gold dye `plants:dye_gold` | Gold dye ×2; by-product: Waterskin ×1 | Goldbloom ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Craftsmanship 8 | 8 | 3. Pottery and early metalworking | — |
| Apple pie `plants:apple_pie` | Apple pie ×2 | Flour ×4, Apple ×3, Honey ×1, Fat or butter ×1 | Kiln | — | 10 s | Cook 7 | 7 | 3. Pottery and early metalworking | — |
| Berry pie `plants:berry_pie` | Berry pie ×2 | Flour ×4, Honey ×1, Fat or butter ×1, Berries (any) ×4 | Kiln | — | 10 s | Cook 7 | 7 | 3. Pottery and early metalworking | — |
| Fish pie `plants:fish_pie` | Fish pie ×2 | Flour ×4, Fat or butter ×1, Fish (any) ×2 | Kiln | — | 10 s | Cook 8 | 4 | 3. Pottery and early metalworking | — |
| Mushroom pie `plants:mushroom_pie` | Mushroom pie ×2 | Flour ×4, Fat or butter ×1, Mushrooms (any) ×6 | Kiln | — | 10 s | Cook 8 | 4 | 3. Pottery and early metalworking | — |
| Rosehip tea `plants:rosehip_tea` | Rosehip tea ×2; by-product: Waterskin ×1 | Waterskin with water ×1, Rose hips (any) ×6 | Campfire (or Fireplace) | clay pot | 4 s | Herbalism 3 | 8 | 3. Pottery and early metalworking | — |
| Vegetable stew `plants:vegetable_stew` | Vegetable stew ×2; by-product: Waterskin ×1 | Turnip ×1, Carrot ×1, Peas ×3, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Mushroom stew `plants:mushroom_stew` | Mushroom stew ×2; by-product: Waterskin ×1 | Turnip ×1, Waterskin with water ×1, Mushrooms (any) ×4 | Campfire (or Fireplace) | clay pot | 5 s | Cook 2 | 8 | 3. Pottery and early metalworking | — |
| Shchi `plants:shchi` | Shchi ×2; by-product: Waterskin ×1 | Cabbage ×1, Potato ×2, Onion ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 3 | 8 | 3. Pottery and early metalworking | — |
| Borscht `plants:borscht` | Borscht ×2; by-product: Waterskin ×1 | Beet ×1, Cabbage ×1, Potato ×1, Onion ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 5 | 8 | 3. Pottery and early metalworking | — |
| Waterskin with water (boil sea water in a pot) `tools:waterskin_full_from_pot` | Waterskin with water ×1; by-product: Salt ×1 (50%) | Waterskin with sea water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 2 | 8 | 3. Pottery and early metalworking | Waterskin with water (boil sea water) `tools:waterskin_full_from_waterskin_sea`, Waterskin with water (melt snow in a pot) `tools:waterskin_full_from_snow` |
| Boiled crayfish `tools:boiled_crayfish` | Boiled crayfish ×5; by-product: Waterskin ×1 | Crayfish ×5, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 5 s | Cook 1 | 8 | 3. Pottery and early metalworking | — |
| Crayfish soup `tools:crayfish_soup` | Crayfish soup ×2; by-product: Waterskin ×1 | Crayfish ×5, Carrot ×1, Waterskin with water ×1 | Campfire (or Fireplace) | clay pot | 6 s | Cook 4 | 8 | 3. Pottery and early metalworking | — |
| Waterskin with water (melt snow in a pot) `tools:waterskin_full_from_snow` | Waterskin with water ×1 | Snow ×6, Waterskin ×1 | Campfire (or Fireplace) | clay pot | 8 s | — | 8 | 3. Pottery and early metalworking | Waterskin with water (boil sea water) `tools:waterskin_full_from_waterskin_sea`, Waterskin with water (boil sea water in a pot) `tools:waterskin_full_from_pot` |
