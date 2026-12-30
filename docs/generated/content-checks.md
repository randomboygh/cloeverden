# Content checks

Written by `tools/content_report.gd` from the data of every mod; do not edit by hand, CI checks that the report is fresh.
Errors fail CI: the validator `tools/validate.gd` finds them too, and also checks the pictures, sounds, models and
each bundle on its own. Warnings do not fail CI. The rules: section 11 of
[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md), the graph: [content-graph.md](content-graph.md).

## Summary

| Check | Kind | Found | What it finds | How to fix |
|---|---|---|---|---|
| Loading and schemas | error | 0 | broken references, fields against the schema, a repeated id, a recipe's station that is no station, wear without a tool, the start's camp, two eras of one order | by the message |
| No source | error | 0 | no recipe makes the item, the world does not give it and the start has none | a recipe or a source in the world (a cell's `item`, a tree's or bush's `log`, `seed`, `fruit`, a plant's `gives`); what a quest or trade gives is marked `source: special` |
| Out of reach | error | 0 | there are ways to the item, but each needs something out of reach | by the reason in the message: give what is missing earlier, another station or tool, one more way |
| No tool | error | 0 | a recipe needs a tool class no item belongs to | an item of that class or another class in the recipe |
| Recipe never made | error | 0 | a material, station or tool of the recipe is out of reach | by the reason in the message, as for «Out of reach» |
| Never grows | error | 0 | a plant, bush or tree grows in no biome, and nothing plants or sows it | put it in a biome (`trees`, `bushes`) or give an item that plants or sows it, and a way to that item |
| No food | error | 0 | nothing an animal eats (`likes`) grows in the world | give the plant a place in the world or fix `likes` |
| Blueprint never finished | error | 0 | a ready blueprint asks for a block or a thing no one can make or find (what only a special source gives counts as such): its ghost stays a ghost | another block or thing in the blueprint, or a recipe or a source in the world for what it asks for |
| Closed circle | error | 0 | each thing of the circle needs the next, and the circle cannot be entered from outside | a way to one thing of the circle without the others: another recipe, a source in the world, a tool earlier |
| Era before its way | error | 0 | the item's `era` is earlier than the one it can be had in: a recipe needs a thing of a later era, or only a tool of a later era gets it | raise the item's `era`, give it an earlier way or fix the era of what it needs |
| Dead end | warning | 30 | the thing can be had, but no recipe uses it up, nothing is mended with it, and it is for nothing itself: no tool, station, block, seed, food, cure, fuel or light | a recipe that uses it up, or a use; or take it out of its source |
| Station of one recipe | warning | 15 | the station makes one recipe or none | more recipes at the station, or move the recipe to another |
| Twins | warning | 12 | the things are alike in all they do and in what needs them | tell their properties or uses apart, or keep one |
| Profitable circle | warning | 0 | a circle of recipes gives back more of a thing than it took (the other materials of its recipes not counted): an endless source | even out the amounts in the circle's recipes |
| Material never appears | warning | 0 | the generator lays it for no role, and no item places it | a role in a biome or an item with `place` |
| Long chain | warning | 3 | the thing is farther from the start than its era expects (the era's `depth`): a long chain for an early step | a shorter chain, a later `era` for the thing or a larger `depth` for the era |
| Station before its recipes | warning | 0 | the station can be made at its skill level, and none of the recipes at it is open then: whoever builds it can do nothing there | the station's `skill` and `level` as those of its first recipe, or that recipe open earlier |
| Recipe before its station | warning | 0 | the recipe opens at a lower level of the same skill than the station it is made at | the recipe's `level` no lower than its station's, or another station |
| Names | warning | 0 | a name of a recipe, tool, ore or tag against the rules (section 3) | rename, the old name into `was` |

## Found

### Dead end (30)

- Stag antlers `animals:stag_antlers`
- Moose antlers `animals:moose_antlers`
- Ibex horns `animals:ibex_horns`
- Gazelle horns `animals:gazelle_horns`
- Yak horns `animals:yak_horns`
- Boar tusks `animals:boar_tusks`
- Bear claw `animals:bear_claw`
- Wolf fang `animals:wolf_fang`
- Crocodile skull `animals:crocodile_skull`
- Lock of a lion's mane `animals:lion_mane`
- Ostrich plume `animals:ostrich_plume`
- Golden eagle feather `animals:eagle_feather`
- Viper slough `animals:viper_slough`
- Blank book `tools:blank_book`
- Book `tools:book`
- Packs `animals:packs`
- Cart `animals:cart`
- Saddle `animals:saddle`
- Saddlebags `animals:saddlebags`
- Fire arrow `tools:fire_arrow`
- Kite `tools:kite`
- Blank note `tools:blank_note`
- Hanging basket of wild flowers `plants:hanging_basket`
- Hanging basket of yellow flowers `plants:hanging_basket_yellow`
- Hanging basket of white flowers `plants:hanging_basket_white`
- Hanging basket of red flowers `plants:hanging_basket_red`
- Hanging basket of pink flowers `plants:hanging_basket_pink`
- Hanging basket of orange flowers `plants:hanging_basket_orange`
- Hanging basket of violet flowers `plants:hanging_basket_violet`
- Hanging basket of blue flowers `plants:hanging_basket_blue`

### Station of one recipe (15)

- Sunken rowing boat `tools:sunken_rowboat`: no recipe
- Sunken fishing boat `tools:sunken_longboat`: no recipe
- Ribs of an old boat `tools:sunken_ribs`: no recipe
- Weather vane `tools:weather_vane`: no recipe
- Wall flag `tools:banner_small`: no recipe
- Team banner `tools:banner`: no recipe
- Great banner `tools:banner_large`: no recipe
- Pumpkin scarecrow `plants:pumpkin_scarecrow`: no recipe
- Greenhouse `tools:greenhouse`: no recipe
- Bell `tools:bell`: no recipe
- Scarecrow `tools:scarecrow`: no recipe
- Sundial `tools:sundial`: no recipe
- Straw target `tools:straw_target`: no recipe
- Straw dummy `tools:straw_dummy`: no recipe
- Wind chime `tools:wind_chime`: no recipe

### Twins (12)

- Mushroom `plants:mushroom`, Honey fungus `plants:honey_fungus`
- Coral beads `materials:coral_beads`, Shell beads `tools:shell_beads`, Amber pendant `tools:amber_pendant`
- Strange brew `tools:pot_odd`, Solyanka `tools:pot_mixed`, Pot roast `tools:pot_roast`, Fisherman's soup `tools:pot_fish`, Porridge `tools:pot_porridge`, Mushroom soup `tools:pot_mushroom`, Milk soup `tools:pot_milk`, Garden soup `tools:pot_vegetable`, Egg soup `tools:pot_egg`
- Caught hare `tools:live_rabbit`, Live rooster `animals:live_rooster`
- Salmon `animals:salmon`, Pink salmon in spawning dress `animals:spawning_pink`
- Cabbage white `animals:butterfly_white`, Brimstone `animals:butterfly_yellow`, Small tortoiseshell `animals:butterfly_orange`, Common blue `animals:butterfly_blue`, Purple emperor `animals:butterfly_purple`, Ladybird `animals:ladybird`, Stag beetle `animals:stag_beetle`, Rose chafer `animals:rose_chafer`, Grasshopper `animals:grasshopper`, Dragonfly `animals:dragonfly`
- Treasure map `tools:cache_map`, Traveller's note `resources:traveller_note`, Sheet of notes `resources:sea_tune`, Piece of a map `resources:treasure_map`
- Bottle with a message `resources:message_bottle`, Bottle for a message `resources:post_bottle`, Bottle with a message `resources:sealed_bottle`
- Braided bracelet `tools:bracelet`, Copper ring `tools:copper_ring`, Silver ring `tools:silver_ring`, Pearl ring `animals:pearl_ring`
- Sky lantern `tools:sky_lantern`, Round sky lantern `tools:sky_lantern_round`, Box sky lantern `tools:sky_lantern_box`, Fallen lantern `tools:sky_lantern_fallen`
- Wreath of wild flowers `plants:wild_wreath`, Flower wreath `plants:flower_wreath`
- Thyme tea `plants:thyme_tea`, Mint tea `plants:mint_tea`

### Long chain (3)

- Shrub hedge `plants:shrub_hedge`: depth 7, era «Primitive tools» expects up to 6
- Juniper hedge `plants:juniper_hedge`: depth 7, era «Primitive tools» expects up to 6
- Rosehip hedge `plants:rosehip_hedge`: depth 7, era «Primitive tools» expects up to 6
