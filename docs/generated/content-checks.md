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
| Closed circle | error | 0 | each thing of the circle needs the next, and the circle cannot be entered from outside | a way to one thing of the circle without the others: another recipe, a source in the world, a tool earlier |
| Era before its way | error | 0 | the item's `era` is earlier than the one it can be had in: a recipe needs a thing of a later era, or only a tool of a later era gets it | raise the item's `era`, give it an earlier way or fix the era of what it needs |
| Dead end | warning | 5 | the thing can be had, but no recipe uses it up, nothing is mended with it, and it is for nothing itself: no tool, station, block, seed, food, cure, fuel or light | a recipe that uses it up, or a use; or take it out of its source |
| Station of one recipe | warning | 12 | the station makes one recipe or none | more recipes at the station, or move the recipe to another |
| Twins | warning | 10 | the things are alike in all they do and in what needs them | tell their properties or uses apart, or keep one |
| Profitable circle | warning | 0 | a circle of recipes gives back more of a thing than it took (the other materials of its recipes not counted): an endless source | even out the amounts in the circle's recipes |
| Material never appears | warning | 0 | the generator lays it for no role, and no item places it | a role in a biome or an item with `place` |
| Long chain | warning | 4 | the thing is farther from the start than its era expects (the era's `depth`): a long chain for an early step | a shorter chain, a later `era` for the thing or a larger `depth` for the era |
| Names | warning | 0 | a name of a recipe, tool, ore or tag against the rules (section 3) | rename, the old name into `was` |

## Found

### Dead end (5)

- Blank book `tools:blank_book`
- Book `tools:book`
- Rope with a grappling hook `tools:grapple`
- Kite `tools:kite`
- Blank note `tools:blank_note`

### Station of one recipe (12)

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

### Twins (10)

- Mushroom `plants:mushroom`, Honey fungus `plants:honey_fungus`
- Coral beads `materials:coral_beads`, Shell beads `tools:shell_beads`, Amber pendant `tools:amber_pendant`
- Cabbage white `animals:butterfly_white`, Brimstone `animals:butterfly_yellow`, Small tortoiseshell `animals:butterfly_orange`, Common blue `animals:butterfly_blue`, Purple emperor `animals:butterfly_purple`, Ladybird `animals:ladybird`, Stag beetle `animals:stag_beetle`, Rose chafer `animals:rose_chafer`, Grasshopper `animals:grasshopper`, Dragonfly `animals:dragonfly`
- Bottle with a message `resources:message_bottle`, Bottle for a message `resources:post_bottle`, Bottle with a message `resources:sealed_bottle`
- Traveller's note `resources:traveller_note`, Sheet of notes `resources:sea_tune`, Piece of a map `resources:treasure_map`
- Braided bracelet `tools:bracelet`, Copper ring `tools:copper_ring`, Silver ring `tools:silver_ring`, Pearl ring `animals:pearl_ring`
- Lantern `tools:lantern`, Sulphur lantern `tools:sulfur_lantern`
- Empty lantern `tools:lantern_empty`, Empty sulphur lantern `tools:sulfur_lantern_empty`
- Wreath of wild flowers `plants:wild_wreath`, Flower wreath `plants:flower_wreath`
- Thyme tea `plants:thyme_tea`, Mint tea `plants:mint_tea`

### Long chain (4)

- Cut basalt `resources:cut_basalt`: depth 15, era «Iron» expects up to 14
- Sulphur torch `tools:sulfur_torch`: depth 15, era «Iron» expects up to 14
- Sulphur lantern `tools:sulfur_lantern`: depth 15, era «Iron» expects up to 14
- Empty sulphur lantern `tools:sulfur_lantern_empty`: depth 15, era «Iron» expects up to 14
