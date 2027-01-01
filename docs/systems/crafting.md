# Crafting, stations and things on cells

Status: ACTIVE. A Russian copy: [crafting_RU.md](crafting_RU.md).

**Purpose.** Which recipes a character knows, the queue of work at a station, the wear, sharpening and repair of tools;
the things that stand on cells and are not cells: chests, workbenches, furnaces, forges, campfires, ladders,
doors and windows.

**Where to look.** This page is the overview; the files and the detail are split by topic into `crafting/`: read
only the page the change reaches.

| Topic | Page |
|---|---|
| One character's crafting, recipes known, quality, the queue, the registry of recipes. | [crafting/workshop.md](crafting/workshop.md) |
| `placed.gd`, models of things, the crafting panel. | [crafting/placed.md](crafting/placed.md) |
| Drawings in chalk, charcoal and ochre on walls and floors. | [crafting/drawings.md](crafting/drawings.md) |
| A dish of up to four products of any kind in the pot over a fire. | [crafting/own-dish.md](crafting/own-dish.md) |
| What is laid into a kiln, a forge, a drying rack and turns there into what is made of it. | [crafting/station-loads.md](crafting/station-loads.md) |
| Stations by flags, the size and turn of a thing. | [crafting/stations-size.md](crafting/stations-size.md) |
| Living hedges: planted, grown, overgrown, trimmed. | [crafting/hedges.md](crafting/hedges.md) |
| Zip lines: posts, the rope, the rope arrow, the ride; the long rope. | [crafting/zip-lines.md](crafting/zip-lines.md) |
| Moving and turning, furniture, the snowman, openings with the wall mended. | [crafting/furniture-openings.md](crafting/furniture-openings.md) |
| Draughts and chess on a game table or a board laid on a table. | [crafting/board-games.md](crafting/board-games.md) |
| Durak and poker at a card table or round a pack laid on a table. | [crafting/card-games.md](crafting/card-games.md) |
| A music box on a table or a shelf that plays a melody by itself. | [crafting/music-box.md](crafting/music-box.md) |

**Data.** The recipes are the kind `recipes` in the bundles of tools, materials and plants: `makes`, `count`,
`also` (by-products: `item`, `count`, `chance`), `needs` (spent when the work gets into the queue), `any` (spent as
`needs` is, but any items of a group: `{fish: 2}` takes two fish of any kind, mixed too; an item's `groups` puts it in
a group, `Items.in_group`; the kind the bag holds most of goes first, `Crafting.take`), `at`
(the station), `tools` (classes of tools, one each in the bag while the work goes, not spent; the clay pot and
the crucible are tools of their own classes `pot` and `crucible` with no wear, decision of 2026-12-19), `wear` (how many blows the product takes off the tool of each class), `process` (`craft`, `refine`,
`smelt`, `cook` — for reports), `time`; the fields and examples — section 6 of
[BUNDLE_SYSTEM.md](../specifications/BUNDLE_SYSTEM.md). A station is looked up by role (`Items.with_prop`), the
campfire's fuel — by `fuel` (`Items.fuel_in`, how long it burns — `Items.fuel_time`); the models —
`models/<model>.png`. Wear and repair are on by default (`Rules.tool_wear`, the switch «Tool wear» on
«Testing» turns it off; the tools' durabilities and the skill's care — `docs/balance/GAME_BALANCE_DESIGN.md`). An item
with `sharpens` is a whetstone (`src/shared/game/craft/whetstone.gd`): it sharpens the bag's tools of those classes anywhere,
grinding `sharpen_loss` of what it gives back off them, till a workbench mends them whole.

**Limits.** The solid parts of a thing `Placed.read_footprints` reads from its voxel model (the bundle's PNG)
at loading the mods, without the client; a thing without a model is solid as a crate (`CRATE_BOX`). The boxes are
worked out once for every `Placed` of a start of the game (the client's copy and the server's, `_shapes`, kept while
`Items.BY_ID` is the same dictionary); a hot reload of the mods reads them anew (`read_footprints(true)`).

**Tests.** `tests/unit/content/content_test.gd` (`crafting`: the queue and the works' numbers),
`tests/unit/hands/actions_placed_test.gd` (`placed`, `stairs_placed`, `furniture` — furniture, a seat and keeping),
`actions_test.gd` (`snowman_melts` — melting, a save, what a snowman leaves),
`actions_doors_test.gd` (`openings` — windows, doors 2×2 and 2×3, `move_openings` — a door and a window moved along a wall, the
remembered blocks, the bag and ghost blocks, turned where it stands, taken back, an old save's door,
and `tests/unit/hands/fences_test.gd` — a fence, a wicket and gates, a
hatch, a ladder; a fireplace, `station_flags` — a station of another class that replaces a workbench and is
placed with a knife, a crate of 4 places, repair by a flag; `content_test.gd` `recipe_groups` — a recipe of any fish,
what it lacks, the kind taken first, the old recipes of each kind led to it; `recipe_fields` — a mould in the bag is not spent
and holds the work, a knife wears per product and breaks, a by-product by chance from the work's number),
`tests/unit/player/character_test.gd` (`wear`), `tests/unit/hands/whetstone_test.gd` (what a sharpening gives and takes, which tool
it takes, a workbench after it, the ways a ground tool goes), `tests/unit/hands/quality_test.gd` (stacks, heaps, what is made,
durability, the harvest, old saves), `tests/progress_test.gd` (with an empty bag: gathers, places stations and
makes every recipe), `tests/unit/content/graph_test.gd` and `tools/validate.gd` (the graph: every recipe is reachable
from the start with the gathering tools, with no closed circles). What comes of what and at which station —
`docs/generated/content-graph.md`, all recipes by processes — `content-recipes.md`.

**In more detail.** `plan/design/crafting.md`, `plan/design/first-hours.md`, the mod's README
`content/tools/`.
