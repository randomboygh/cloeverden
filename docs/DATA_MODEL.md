# The data model

Status: ACTIVE, checked against the code on 2026-12-28 (PR #1991). The loader's code:
[systems/content.md](systems/content.md). A Russian copy: [DATA_MODEL_RU.md](DATA_MODEL_RU.md).

## What there already is and what there is not yet

**Implemented (PR #19, #161, #163–#178; the bundle system by decision 152 — PR #238–#248):** content is the
mods' data in YAML checked against schemas; a mod is a folder under `content/`, divided into **bundles**
(parts that can be switched on and off: each beast, plant, tool, station, biome); the bundles'
dependencies are derived from the records' references (hard and soft); a world remembers its set of
bundles; the «New world» → «Mods» screen switches mods and bundles on and off; patches of other
records; conversions of old saves.

Since then: one's own mods from a folder beside the game or of the app and from a zip, a server that gives its mods
to those who join (decision 189), the editor in the game, the generator's numbers as data (the kind `terrain`).

**Not implemented:** mods' scripts, data for the weather. The bundle system
by the spec `bundles.md` (decision 152: kinds of links, the graph and the check of dead ends, wider
recipes, open stations and tools, the start and eras as data) is built; its rules are in
[specifications/BUNDLE_SYSTEM.md](specifications/BUNDLE_SYSTEM.md), here is a summary of what is in the
code. The word «bundle» means a part of a mod that can be switched; what the spec calls a bundle is a
record (an entity).

## Mods and bundles on disk

```
content/<mod>/mod.yaml            id, title, version, api (1), requires, wants, hand
content/<mod>/README.md           how the mod is built (`README_RU.md`: its Russian copy)
content/<mod>/<bundle>/bundle.yaml title, requires, wants, joins (its creatures come into begun worlds), hand
content/<mod>/<bundle>/data/<kind>.yaml   records
content/<mod>/<bundle>/{sprites,icons,models,textures,sounds}/   the bundle's assets
content/<mod>/common/             assets shared by the mod's bundles (Content.asset looks in the bundle, then here)
```

A mod with no bundle folders is one bundle named like the mod (`core`, `music`). A bundle's id is
`mod/bundle` (`animals/wolf`). The mods now (every bundle by name —
[generated/content-index.md](generated/content-index.md)): `core` (air, stone, water, soil, grass —
`Mat.KNOWN`; the campfire, rot, the human, the player's sprites, the start of a new world, eras, skills, the knowledge book's articles with the event each is needed at, a newcomer's milestones and the loading screen's tips `guide`),
`resources` (what the land gives: wood, stone, soil, fibre, peat, salt, snow, the rocks of caves and volcanoes;
their cells), `materials` (what is made of it: metals, planks, brick, roof tiles, cloth, leather, tar, glass, paper;
cells of walls, roofs and ores), `tools` (tools, weapons, light, stations, chests, clothes and bags, doors, windows,
furniture, vessels, instruments), `plants` (trees, shrubs, grasses, crops, mushrooms, what is cooked and dyed of
them; cells of log and leaves; `common/` — shared bark and models), `animals` (beasts, birds, fish, insects and what
they give), `biomes`, `sounds` (nature, player, ui), `music` (notes and themes).

## Records and ids

- A record is a dictionary with `id` and `title`; the id is `mod:name` (lower-case Latin letters, digits,
  `_`). A record in any bundle of a mod gets the mod's namespace: `wolf` in `animals/wolf` is
  `animals:wolf`; a reference with no namespace means the mod of the file where it is written (in a patch
  of another's record — the patch's mod). The loader adds the fields `mod` and `bundle` to records.
- A record with an id that another bundle already has replaces that one only with `replaces: true` (and
  loads after it); without it — an error. `patch: true` changes only the data of the fields; a key with `+`
  at the end (`diet+: [plants]`, `needs+: {materials:cord: 1}`) adds to a list or to amounts, including to
  the default value of an unwritten field. A patch of a record of a switched-off bundle is skipped.
- The meaning of the fields is described by a comment at the start of each YAML and by the schema `SCHEMAS`
  in `src/shared/content/content_schema.gd` and a file a kind in `src/shared/content/schema/` (a part of `content.gd`; the types `bool`, `int`, `float`,
  `string`, `word` — a lower-case word, an open class: an item's `tool`, a station's `prop`, a mod may
  start its own, `color`, `vec3`, `enum`, `list`, `ref:<kind>`, `sound`, `amounts`, `shares`, `colors` —
  colours by the names of the keys `keys`, `entries` — a list of dictionaries with their own fields
  `fields`, each checked as a record: `camp: [{item: campfire, at: [-4, 4]}]`; `group` — the fields of one mechanic together, a
  dictionary checked the same way: `hive: {days: 2, reach: 8}`; `default`, `min` / `max`,
  `soft`). Every field that is a reference has a kind of link `rel` written (`ContentLinks.RELATIONS`: `drops`,
  `produces`, `consumes`, `requires_station`…) and, where the link gives an action, `via`
  (`ContentLinks.ACTIONS`: `dig`, `fell`, `gather`…): the content graph is built from them
  (`src/shared/content/content_graph.gd`). It goes from the start by the hands' rules and demands that
  every item and recipe be reachable and every plant grow somewhere; an item that a quest or trade gives is
  marked `source: special`. It also derives the era of every thing (the kind `eras`, section 9 of
  [specifications/BUNDLE_SYSTEM.md](specifications/BUNDLE_SYSTEM.md)): `era` is written at the item that
  opens a step; a thing with a written era earlier than the one in which it can be got is an error, a thing
  deeper than the `depth` of its era is a warning. The graph, the chains, the map of eras and what the
  checks found — [generated/content-graph.md](generated/content-graph.md),
  [generated/content-checks.md](generated/content-checks.md).
- The common fields of any record (`Content.COMMON`): `description` — the text for a player, `tags` — marks
  for reports and search, `provisional` — which numbers of the record are provisional (the names of its
  fields), `was` — the ids it had before: a save with an old id finds it (`Content.canon(kind, id)`, used by
  `Items.canon`, `Crafting.canon`, `Mat.remap`). An old id that a live record still bears, or named by two
  records, is an error. An item dropped from the game is paid back in what it was made of: the item naming it
  in `was` says how many of itself each old one becomes (`was_count`, `Items.canon_count`; old oars are
  3 planks).
- Where a record is from: `Content.origin(kind, id)` — the bundle where it is defined, who replaced it and
  who patched it; the registry of all records with categories, links and the result of the checks —
  [generated/content-index.md](generated/content-index.md) (`tools/content_report.gd`).
- Names against the rules (section 3 of [specifications/BUNDLE_SYSTEM.md](specifications/BUNDLE_SYSTEM.md):
  a recipe is named after the item or `<item>_from_<input>`, a tool `<material>_<thing>` (one that never wears, a vessel like `pot`, by its name alone), an ore
  `<metal>_ore`, a tag is a lower-case word) — warnings `Content.warnings`: the validator prints them but
  does not fail.

How many records of each kind there are is in [generated/content-index.md](generated/content-index.md).

| Kind | Registry | What it describes |
|---|---|---|
| `materials` | `materials.gd` (`Mat`) | cells: hardness (`hardness`, a gate by strength; ground of a shovel harder than 1 comes to no hand and no pickaxe) and toughness (`toughness`, the time of a blow), roof, slopes, role, soil for the shader, what it gives and what digs it, what it is trodden into (`tread`, `tread_steps`, a path's `overgrow_days`), what a forest fire leaves of it and the stages of the burn (`scorch`, `regrow`, `regrow_days`, `saplings`), how fast it is walked (`pace`), whether it is a road laid into the top of natural ground in place of it (`laid`: paving, a boardwalk), the colour of the flames that burn on it by night round a crater (`rim_flame`), the marks drawn over it (`marks` of natural ground, ores and beds, `wear` of what is laid by hand; `docs/systems/rendering/marks.md`), the sounds of a step and a blow |
| `items` | `items.gd` | items: weight, stack, food, what it places, the tool class (`tool`), the groups it is one of for recipes that take any of a group (`groups`: fish, berries, mushrooms; `kept_back`: taken only when the others of it run out), a weapon's range and projectile (`range`, `ammo`), how much better a rod lures fish (`lure`), a cast net's width in cells and the three colours of its cord (`net_wide`, `net_cord`), the class of a thing on cells (`prop`; the square by the model's slice, 16 voxels — 2×2, 8 — one cell; placed facing the player), what of it shows its age as it stands (`weathers`: wood, iron) and its flags (`storage`, `open_to_all` — a thing that stores anyone may open in any claim (a box for travellers), `alone` — a station that works by itself (a kiln, a drying rack: StationLoads), `fire`, `repairs`, `serves`, `place_tool`, `claims`, `steps` — the steps of a ladder, `door` — a door, `window` — a window, `fence` — a fence, with `door` a wicket or a gate, `hatch` — a hatch with `door`, `ladder` — a leaning ladder, `arch` — walked under, only what stands on the ground solid: two tusks over a way, `sign_lines`/`sign_width` — a sign: lines and signs in a line, `wall` — hung on a wall, `placed_model` — its model set down when not its `model` (a note lies rolled up, hangs flat), `note.to`/`note.here`/`note.letters`/`note.lines` — a blank note, the written note it becomes and the letters and lines that holds (Notes), `canvas.width`/`canvas.height`/`canvas.at` — a canvas painted on a wall: its points across and down and the voxel level of the picture's bottom (Picture), `canvas.frames` — the colours its frame may be chosen in, `canvas.picture` — the picture it comes painted with from the workbench, `photo_needs` — what putting a picture of the photo mode on it takes (PhotoPrint), `canvas.fringe` — a woven rug: a canvas lying on the floor when not `wall`, fringed in this colour at its short ends, `hangs_as`/`lies_as` — the `wall` twin a rug becomes tapped onto the side of a wall in the build mode, and the rug that twin is again taken down, `banner` — a banner: its canvas a cloth hung from `banner_hoist` (the point of its model, voxels: a pole's top, a wall rod's end) that the wind blows out, set down only on land claimed, `furniture` — furniture, not a station; `seat` — rest nearby is quicker, `keeps` — the share of the spoiling speed in storage), fuel, light (`candle_flame` — a candle's still flickering flame, not a torch's sparks; `flame_tint` — the colour its flame burns and shines in: volcanic sulphur's blue; `glow_inside` — its flame and light inside its model, seen through the voxels that glow: a lantern, a pumpkin lantern; `floats` — set down only on open water, where it bobs: a floating lantern; `refill_with` — the one item an empty one is refilled with, not lamp oil; `heats` — a lamp that warms a little, the degrees at its flame), how many seconds the stone of a hearth warms on after its fire is out (`fire.keeps_heat`, a soapstone stove), what is worn and where (`wear_on`: head, body, legs, feet, back; neck, wrists, ornament for looks only) and how it looks on the figure (`look`), the share of deep snow's slowing and tiring it takes off worn on the feet (`snow_walk`, snowshoes), how many times faster it goes on ice and the share of the pace left on the ground worn on the feet (`skate`, `skate_land`, skates), the share of the wetting of rain and snow it keeps off worn (`rain_guard`, a tarred cloak), how many degrees of the sun's heat its shade takes off by day (`sun_guard`, a straw hat), how far a faint glow of its `cold_light` reaches round the one wearing it with no light held (`worn_light`, a crystal pendant), the three colours of a thing that can be dyed (`cloth`; furniture also the model's colours that take it, `model_cloth`, and how much, `dye_strength`), a dye vat's reach for things set down (`dye_reach`) and the three shades of a dye (`dye`) and those it paints a canvas in (`paint`), the biomes a find comes out in (`found.lands`), how deep it must be dug (`found.below`, levels), with how strong a tool (`found.power`, obsidian in a lava cave, a tusk in a glacier's ice) and whether it is a fossil that opens the book's article (`fossil`), what a storm washes up on the sea's sand (`washes_up` — the chance a shore column gets one in a day of full wind, `washed_days` — how long it lies; `glint` — lying on the ground it twinkles now and then on its glass, that many pixels up, while someone walks within 3 units: the client's DropGlints), a shellfish in the wet sand at the water's edge (`burrows` — the chance a cell of that sand breathes bubbles with one of it on a day, dug up with the sand; a gold pan's `pan.finds` (item → the chance a wash in a river finds it), `pan.lode` (the one richer high over the sea, `pan.rise` cells, and no more than `pan.spot` a day per stretch of river); `burrows.by` — the water it lives by: sea, or fresh for lakes and rivers; `burrows.count` — how many a dig gives; Shellfish), a thing opened in the bag (`opens.to` — what it gives instead of itself: the message bottle), a board for draughts and chess (`board_game`), a note with words (`notes` — the texts one of which it comes with), a piece of a map (`treasure_map` — how far its cross lies, least and most cells; `treasure` — what is buried there, found by whoever digs first), a chest found full (`loot` — the shares of what it may hold, `loot_count` — how many things; Treasure), a bottle of one's own sent by sea (`casts_to` — the sealed bottle it sails as, thrown from the bag by the sea with a written note and at most one thing of its `storage` no heavier than `cast_weight`; `sails_days` — the days before a storm washes it up near another player, `sails_home_days` — near the one who threw it with nobody else to find it; `sea_post` — a sealed bottle whose slot's text keeps the note and the thing; a sky lantern let go into the sky: `sky_lantern.kind` — its shape, `sky_lantern.height`, `sky_lantern.drift`, `sky_lantern.lands_as` and `sky_lantern.lies_days` — what one with a note comes down as and for how long, `sky_post` on that; SeaPost; the only `storage` not set down), how many days what nature drops of it lies (`lies_days`: a storm's branches, ripe fruit fallen, berries knocked off), what a fire leaves when it burns down (`ashes`), how long it melts in warm air and what it leaves (`melts`, `melts_to`), a flat picture in 4 views by melting stage instead of a model (`picture`, `sprites/things/`), a dye vat and what washes a dye out at it (`washes`) and how many cells a bag on the back gives (`bag_slots`), a quiver's own cells and what goes into them (`quiver_slots`, `quiver_of`), a raft or a boat (`vessel.speed` — the share of a walking step on water, `vessel.seats`, `vessel.board_swing` — seconds a launch or boarding takes, `vessel.oars` — how it is rowed: 2 a pair of oars at its oarlocks, 1 one short oar paddled, 0 none (they come with it), `vessel.windage` — how the wind drifts it, `vessel.hull` — half its width, half its length and the bow's narrowing in cells: the part of the model that must lie on open water), a fertiliser put on a bed (`fertilises` — how many times faster its crop grows until reaped, compost; `feeds_for` — for that many harvests, volcanic ash), what is put in a bed so and keeps it wet that many times longer (`keeps_wet`, pumice), a beehive (`hive.days` — combs a day in full bloom, `hive.holds`, `hive.reach` — cells around it counted for bloom, `hive.settle` — days a swarm takes on average, `hive.bloom` — the least bloom a swarm settles at, `hive.comb`, `hive.bees` — the comb and the colony items, `hive.sting`, `hive.stung` — the chance and the illness of a sting when opened; `calms_bees` — held, bees do not sting, a light only lit), a live insect caught with a net (`insect.here`; `insect.of`, `insect.tint` — the creature and tint it is caught off, else `insect.where` — swept out of grass, flowers or water, in `insect.seasons`, by `insect.time`, with `insect.chance` a sweep) and a case on a wall it is pinned in (`pins` — its places, `pins_across` — in a row), a fish's weight when caught (`catch_weight` — the lightest and heaviest kg, `trophy` — from what weight it is a trophy keeping its weight and angler) and a board on a wall a trophy hangs on (`trophy_board`), a live trap (`trap` — to how many cells the bait in it calls beasts; `trap_picky` — a snare: only the creatures whose `trap_in` names it, caught dead) and a beast caught in it (`alive`), a fish trap set on the bottom of water a cell deep (`in_water`; `fish_trap.chance` — to how many cells it calls fish, `fish_trap.holds` — how many it holds, `fish_trap.bait` — the bait that calls them far more often, `fish_trap.days` — the days a baited one far from players takes on average to catch one), a crayfish trap (`night_catch.item` — what crawls into it in the dark hours, `night_catch.mean` — how many a whole night with bait, `night_catch.bare` — the share without, `night_catch.holds`, `night_catch.bait` — the baits, one eaten a catch), a trap for large beasts (`big_trap`: `pit` — a cover laid over a pit, `noose` — a big snare; `holds_days` — the game days a pit holds its beast), how far fire scares beasts (`scares`), the sprite and animation in the hand, a special source (`source: special`), health a cure gives (`heal`, at once or over `heal_time` seconds), seconds of visions when eaten (`visions`), how much the body's warmth drops when it is eaten or drunk (`chills`: a handful of snow, berries in ice, `Vitals.chill`), the energy it gives back at once (`wakes`: the tea of golden root, chocolate), mugs of strong drink one adds (`strong`: past three the walk sways), what it ferments into in a store with `brews` (a fermenting barrel) and in how many game days (`ferments.to`, `ferments.days`; `ferments.inside` — the one store it does so in, a cheese press for a young cheese, `brews_picky` — a store that works on nothing but what names it so), a pail that milks a tame cow held empty in the hand (`milks`), for a station the best quality a thing made there can be (`quality_cap`), bellows that blow into the stations named when set down beside them (`bellows.stations`: work there `bellows.pace` times faster, fuel burnt at `bellows.fuel` of the pace), where the smoke of a fire in a hearth of its own comes out of its model (`fire.smoke`, voxels like `flame`: a smokehouse's ridge), a bell rung by a touch (`bell.reach` — how many cells its peal is heard, `bell.sound` — which sound that is, `bell.call` — seconds the ringer and their team see it on the minimap), a plate that says the day the last stone fell from the sky before it was made (`day_plate`), a musical instrument (`instrument.kind` — the melody's track it plays along, `instrument.sound`, `instrument.high`, `instrument.octave`, `instrument.bend`, `instrument.hold` — how a note of a row sounds, `instrument.lowest`, `instrument.highest` — the keys played live, `instrument.anim` — the figure's animation playing it, Music), a product a pot takes and a dish it makes (`pot.kind`, `pot.amount`, `pot.food`, `pot.look`, `pot.color`; `meal.made`, `meal.has`, `meal.tastes`, `meal.rank`, `meal.share`, `meal.bowls`, `meal.time`, `meal.level`, `meal.at`, `meal.water`: [systems/crafting/own-dish.md](systems/crafting/own-dish.md)), a whetstone (`sharpens` — the classes of tools it makes keen again anywhere, `durability` how many times, `sharpen_loss` — the share of the strokes given back that is ground off the tool for good; none that is `brittle`: glass; Whetstone), a cup hung on a trunk for the sap of a tree (`taps` — the portions it holds, `tap_days` — the days of the game they run in, Taps), a ball that is kicked and rolls (`ball` — its fastest, world units a second, Balls), a clock (`strikes` — how many cells its strokes are heard; a tap reads the time), worn: how much less shallow water and a bog slow (`wade_walk`), how much less swimming tires, never drowning one with no strength left (`buoys`), the era the item opens (`era`), the kind the bag and the craft tab sort it by when its fields do not tell it (`category`) and whether its picture stands for that kind on the tabs (`tab_icon`) |
| `recipes` | `crafting.gd` | what is made (`makes`, `count`) and what comes out on the side with a chance (`also`), what is spent (`needs`; `any`: so many of any items of a group, an item's `groups`; `main`: the group it is made of above all, for a station it is laid into, else the first of `needs`), where (`at`), by which classes of tools in the bag, not spent (`tools`; the clay pot and the crucible are tools of classes `pot`, `crucible` with no wear) and with what wear per product (`wear`), what kind of work it is (`process`: making, processing, smelting and firing, cooking), what share of the water of the vessels it takes boils off (`boils_off`), how much time, the best quality of what it makes (`quality_cap`), the seasons it can be made in (`seasons`, none: all year), the skill level it opens at (`level`, decision 202) and the work whose skill that is (`skill`, none: crafting or cooking by `process`) |
| `creatures` | `ai_rules.gd`, `wildlife.gd` | mass, diet, speed, sight, hours of activity, flies / swims, `menu` (the one the main menu shows on the game's name), a pack, a lair, favourite plants, biomes, voices, health (`health`) and a carcass (`carcass`) for hunting, young a year (`brood`) for the numbers of a district, a bite (`bite`) for attacks on people, a catch (`catch`) for fishing, how readily it comes to a float (`eager`) and how surely a leister takes it (`speared`), the live item in a trap (`trapped`), the trap that catches it and its bait there (`trap_in`, `trap_bait`) and how many days a trap far from players takes on average to catch one (`trap_days`) |
| `trees` | `trees.gd` | its looks (`picture`, required: its `tree/look.yaml`, which names its 3D looks' `volume.yaml`), the shape of a young tree's trunk and crown, leaves, blossoming, bark, what felling gives, how its seeds take root on their own (`seeding`, `seed_reach`, `seed_room`, `seed_tries`), when a stump left in the ground grows back (`stump_sprouts`), how much its blossom feeds bees (`nectar`), the sap a cup hung on it gathers (`sap`), the least power of an axe that fells it (`hardness`: mahogany 5, iron), the moss, lichen, resin and hollows on its bark (`bark_marks`) |
| `bushes` | `bushes.gd` | the kind of shrub, berries, twigs, the item for planting, how it spreads on its own (`seeding`, `seed_reach`, `seed_tries`) |
| `plants` | `plants.gd` | plants on grass: the kind (`kind`), what they give when mown, where they grow (glowing mushrooms in the woods: the share `forest_chance`; mushrooms against the trunks: the share `trunks`; only on some ground materials: `on`, morels and fireweed on a burn; by water: `near_water`, by fresh water only: `fresh_water`), what a deposit, no plant but what lies on the ground, gives and the tool that breaks it off (`breaks_to`, `dig`, `hardness`: obsidian, sulphur, pumice of a volcano; a mammoth's tusks, soapstone, golden root of the cold lands; `on_map`: the player's map remembers one seen), how much their flowers feed bees (`nectar`), their own picture; a crop's giant (`giant`, a plant of kind `giant`, and `giant_chance`: four ripe beds side by side grow into it), what it crosses into (`crosses`: entries `with` another crop, `makes` the crop, `chance` a day); weeds (kind `weed`, one record: `sprouts` a day on a bed, `under_glass`, `slows` a crop's pace, `grow_days`, `gives` when weeded) |
| `biomes` | `biomes.gd` | a climate window or relief, zone, top, the shares of trees and shrubs, chances, how fast bare ground grows grass back (`grass_back`), sand storms, the map's colour, shades of materials (`tints`), for a kind of cave (`where: cave`) its tier and share, the kind and the lands it takes the place of another under (`instead_of`, `under`), whether a world may be made to start in it and how hard that is (`start`), the picture of its land for that choice (`picture`), what lies over its turf (`marks`) |
| `starts` | `starts.gd` | the start of a new world: the hands' abilities (`hand_power`, `hand_area`, `hand_swing`, `hand_reach`, `hand_mows`, `hand_slow`: `Tools.HAND`), the bag (`bag`) and a camp at the spawn point (`camp`: things with `prop` and a shift in cells); what a start in a chosen biome must have near it (`seek_reach`, `near_share`, `near_water`, `near_trees`, `near_food`: `StartFinder`); the engine takes `core:default`, bundles add to it by a patch (a chest) |
| `terrain` | `terrain.gd` | the world generator's numbers: noises (`noise_<name>: [frequency, octaves]`), the world settings' tables, heights and widths of mountains, rivers, lakes, shores, climate and ground (`LandBase._terrain` copies them into a new generator); the engine takes `core:default`, a mod changes it by a patch, only in worlds made with it (not additive); `generation_test` pins core's land |
| `eras` | `eras.gd` | the eras of progress (in `core`): the order (`order`), to what depth to wait for the era's things (`depth`); a label that the graph checks, it forbids nothing in the game |
| `skills` | `skills.gd` | skills (decision 164): which work grows and speeds them (`role`: gather, chop, dig, craft, smith, build, cook, heal, hunt, fish, swim, farm, endure, carry; `also` for more works of one skill; the engine asks by role; or, in the group `hand`, the mastery of a kind of thing, `Mastery`: tools, arms, clothes, ornaments, furniture); `group` of the «Character» tab; `heir_of` a skill it was split off; a station item's `skill` names the work done at it), the order in the window, the levels (`levels`), the points for the first (`first`) and the growth of the price (`growth`), the speedup at the last level (`speed`), points for a whole thing (`each`: a beast, a fish, a new block; for a skill of recipes the least a recipe gives), the chance of an extra piece (`yield`), how much quality is added at the last level to what is gathered or to the ceiling of what is made (`quality`, points out of 100, decision 181), cheaper in strength (`effort`), care for the tool (`care`), an addition to the blow (`might`: hunting), stalking nearer to the wary beasts (`stealth`: hunting), fewer misses of a shot (`aim`: hunting), medicines heal more and cure sooner (`mend`, `cure`, `guard`: herbalism), fading unused (`fade_after` game days, `fade` a day, never below `fade_floor` of the best; decision 202); the formulas — `docs/balance/GAME_BALANCE_DESIGN.md` |
| `pot_kinds` | `dishes.gd` (`Dishes`) | a kind of products for the pot over a fire: how much more filling it becomes (`food`), what it adds to a bowl (`heal`, `fortify`, `wakes`, `warms`, `drink`), its `taste`, which of them the dish is of first (`order`), how a piece looks (`look`, `color`): [systems/crafting/own-dish.md](systems/crafting/own-dish.md) |
| `sounds` | `content.gd`, `sound.gd` | a sound by name: variants, volume, loop |
| `music` | `music.gd`, `music_score.gd` | a theme of the music, one a moment (by its bare id): scale, keys, beat, chords, the motif (`"degree:beats"`), the notes that play it (`voice`, `answer`, `bass`, `hold`, `sparkle`), choir and sparkle chances, echo, slowing; client only, adds nothing to a world |
| `melodies` | `music.gd` (`Music.presets`), `melody.gd` | a melody every new character finds in its music window (decision 210): its pace (`beat`, seconds a step) and its tracks `main`, `pipe`, `gusli`, `drum` as `Melody.parse` reads them ("row:length", "row+row:length" a chord, "-:length" a rest); additive |
| `illnesses` | `illnesses.gd` (`Illnesses`), `vitals.gd` (`fall_ill`, `cure`) | an illness (decision 210): the chance of it from food past `stale_below` of its freshness (`stale_chance`: at that freshness, at rotten), from a gulp of raw water by hand (`water_chance` a lake or a river, `marsh_chance` a swamp), how long it lasts (`time`, s), how many times faster satiety goes (`hunger`) and how much more stamina costs (`effort`), its picture (`icon`); never takes health; additive |
| `blueprints` | `blueprints.gd` (`Blueprints`), `plans_ready.gd` (`Plans.ready_copy`, `lay_ready`) | a ready blueprint (decision 231): a building the build mode's copy tool lays as a ghost at once, opened at its `level` of building, under its `kind` (home, work, water, guard, yard); its cells as letter `layers` (bottom up, rows north to south) of `size`, a `legend` letter → "part or item [form side] [down]" with `parts` → blocks, `ground` layers in the ground, `things` built with it and `extras` (furniture, when asked) at [x, y, z] turned (a light in `things` with `hang` 0..5: standing, on a wall, under the ceiling); a `stretch` [from, to] of columns repeated along `stretch_axis`, `rise` per repeat; `swap` part → blocks it may be laid of. Items named in full as strings (no bundle bound; not offered when one is missing). Written by `tools/art/blueprints/make_blueprints.py`; additive |
| `phenomena` | `phenomena.gd` (`Phenomena`), `calendar.gd` (`Calendar`) | a rare phenomenon (decision 239): when it comes (`season`, its beginning rolled between the shares `from` and `to`, one year in `every`, by `chance`, a year each with the others of its `group` in their `order`), how long it lasts, comes and goes (`days`, `rise`, `fall`, in days of a season of 14), where (`biomes`), the plants it brings (`cover`, `twos`, `tall`, `drifts`: `plant`, `size`, `over`, `under`, `pure`, `mixed`) or the animals it brings up the rivers (`runs`, `run_most`, `shoal`) or overhead (`flocks`, `flies`, `flocks_a_day`, `flock_lands`), or that a stone falls from the sky (`waits` — the days its hour is waited for, `falls` — how far off, `before_eyes` — the share of the years right before a player, `circle` — how wide the ring on the maps; `season` may be `any`), its `news` and its `mark` on the map; an article opens on meeting one (`guide.phenomena`); additive. See [systems/phenomena.md](systems/phenomena.md) |
| `camps` | `camps.gd` (`Camps`) | a camp a traveller left ([systems/camps.md](systems/camps.md)): the lands it stands in (`biomes`), how far from the start (`far`, cells) and how long after the last one (`rest`, seasons), its `size`, `things`, `cells`, what `lies` about, the chest's `loot` and `loot_count`, the note (`note`, `notes`, `author`, `note_at`); with `water` it is a sunken boat, `deep` cells under the surface |
| `natures` | `natures.gd` (`Natures`), `bonds.gd` (`Bonds`) | the nature of a tame animal ([systems/wildlife/bonds.md](systems/wildlife/bonds.md)): shares of what is usual for how fast it comes to trust (`trust`), eats (`eats`), gives (`gives`), walks (`speed`), how long it gallops (`wind`), how readily the beast of the night picks it (`raids`), and whether it `warns` its owner of one; additive |
| `cards` | `cards.gd` (`Cards`), `album.gd` (`Album`), `card_deeds.gd` (`CardDeeds`) | a collectible card (decision 253): the shelf of the album (`category`, `order`), its `picture` (a PNG in the bundle's `cards/`: four panels of 184×220 with the relief, or one plain) and the same in a few points (`mini`), what gives its parts (`ways`: `event`, what it is done with (a record or a `word`), `parts` for the first such deed of a day) and how many a day at most (`most`); one none of whose ways is left is not in the album; additive. See [systems/cards.md](systems/cards.md) |

## Bundle dependencies

- A reference to a record of another bundle (`needs: {materials:clay: 2}`) loads it earlier. A hard
  reference (the default) with no target in the set — the bundle drops out, the reason is in
  `Content.dropped[b]` (the screen shows «needs X»). A soft one (`soft: true`: the seed and log of a tree,
  the fruit of a shrub, a beast's favourite plants and biomes, what a plant gives, an item's repair, a
  material's bonus and mowing, an item's era) only sets the order: with no target the reference is removed,
  the game does without it (the validator in strict mode reports it all the same).
- `requires` (hard) and `wants` (only the order) in `mod.yaml` or `bundle.yaml` add what is not seen from
  the references. `Content.resolve` orders the set (the core first); roles do not link bundles; references
  to sounds do not either.
- `hand` in `mod.yaml` or `bundle.yaml` (and `assets/hand.yaml` for `assets/`) lists the pictures and sounds
  made or finished by hand, as paths inside the folder (`hand: [models/grave.png]`). The game does not read it;
  the generators of `tools/` leave those files as they are (`tools/hand_art.gd`, `tools/hand_art.py`), and
  `tools/lint.py` fails on a name that is not a file.

## Roles instead of ids

The engine asks for content by role, not by id: a tree and a shrub — by the shares of the column's biome
(`Biomes.tree`, `Biomes.bush`), some tree — `Trees.first(leaves)` (what the biomes grow most), a plant — by
`kind` (`Plants.of_kind`, empty — such a kind does not grow; `custom` — a plant with its own picture), a
station — by `prop` (`Items.with_prop`), a tool — by `tool`, a cell's material — by `role` (`Mat.BEACH`,
`BANK`, `SCREE`, `ORE`, `LOG`, `LEAVES`; -1 — there is none, the generator puts soil or stone), fuel — by
`fuel` (`Items.fuel_in`), what a tree or a shrub gives — by `log`, `twig`, `seed`, `fruit`. By id the code
names only the core's records (`Mat.GRASS`, `Placed.CAMPFIRE`). `items.tool` and `items.prop` are open
classes (the type `word`: a mod starts its own; the engine knows work in the world for the classes of
`Tools.WORLD_KINDS`, what a 2×2 thing does — by its flags); closed by the schema (its lists: `src/shared/content/schema/`) are
`plants.kind`, `materials.role`, `biomes.where` (the climate or a relief), `biomes.zone`, `skills.role`.

## Assets by convention

| Asset | Path in a bundle | Format | Who reads it |
|---|---|---|---|
| A material's texture | `textures/<id>.png` (bark — `textures/<bark>.png`) | 48×16: top, sides, bottom | `PixelTextures`, `Mat.texture_path` |
| A thing's model | `models/<model>.png` (`<model>_1` … `_n`: a store seen with so many things in it or so full, its `fill_models`; `<model>_2`, `_3` …: a heap of so many pieces lying on the ground, its `heap_models`) | a row of square slices by level, alpha 128 — a sheet | `VoxelModel.from_image` |
| An item's icon | `icons/<icon>.png` (drawn by `tools/art/make_icons.gd` from `tools/art/icons/icon_*_art.gd`; a block item without one shows a cube of its texture) | 12×12 | `ItemIcons` |
| A creature's sprite | `sprites/creatures/<sprite>.png` | a row per side (`views`: 1 or 3), the rows once for each of its `breeds`, one under another; `frames` frames in a row (`walk` of them — a step, the last `hop` — hops of a flyer on the ground, after them `attack` — an attack, `call` — a cry, `sit` — sitting, `run`, `hurt`, `death`) | `creatures.gd` |
| A plant's sprite | `sprites/plants/<sprite>.png` | frames 8×24 | `Foliage`, `Plants` |
| An item in the hand | `sprites/held/<sprite>.png` | a carrying frame + a frame of work each | `Figure` |
| A sound | `sounds/<name>.wav` or `<name>_N.wav` | wav | `Sound` |
| A translation | `lang/<code>.yaml` (and `content/<mod>/lang/`) | a dictionary «[key]: text»; a record's `title`/`description` are keys `[<mod>.<kind>.<id>]`, `….about` | `Lang` ([systems/lang.md](systems/lang.md)) |
| The player | `content/core/sprites/player/*.png`, `player.yaml`, `hands.png` | layers | `Figure` |
| Clothes on the figure | `sprites/worn/<look>.png` | a layer of the player's sheet | `Figure.dressed` |

The interface's pictures are `assets/ui/`. The assets are drawn by `tools/make_*` (see
[systems/testing.md](systems/testing.md)).

## Numbers during play

- A cell's material is a number in the order of loading (`core:air` = 0). So a world's set of bundles
  cannot be changed (only supplementing bundles, with no cells, enter an old world); the world stores the
  orders its chunks were written in (`numberings`, with the trees', bushes' and biomes' numbers) and each
  chunk names its own (`order`); they are translated as read (`numbering.gd`).
- The atlas: materials and different barks together are no more than 63 (`PixelTextures.MOST_MATERIALS`, 6
  bits of material in the mesh, `material_bits[63]` in the shader). 61 are used now (2026-12-29): 52 materials and 9
  different barks. A material drawn as `models` of voxels (a druse) takes no place and has no texture: those are numbered
  last (`Mat.TILED`).
- The registries are rebuilt by `Mods.activate(the world's set)` at the start of a world.

## Saves

`world.json`: `format` (2; older ones are migrated as read, `SaveMigrations`), `id` (the world's own number, `WorldStore.id_of`), `seed`, `settings` (the generator), `spawn` (the cell the world starts at, [x, y, z]), `mods` (the world's bundles), `known` (all
the bundles there were at saving: a supplementing bundle the world did not know enters it,
`Mods.of_world`), `content` (the mark of the content's version, now 9), `materials` (ids in the order of
numbers), `levels`, `created`, `saved`, `played`, `sky` (the clock; its `ran` is the seconds of play the world has run), `placed` (things on cells),
`territory` (plots), `plans` (blueprints), `decay` (building decay: the switch, the tended chunks, the
cracks), `nature` (nature's light layer, `WorldData.lights_to_list`: by chunk nobody changed, the things
lying their time and what was gathered from its trees and bushes this spring), `numberings` (the id tables of
numbered kinds), `tame` (the tamed animals), `herds` (wildlife numbers by district), `vessels` (boats),
`ice_holes` (holes cut in the ice, `Ice.to_saved`), `buried` (the chests opened bottles buried and those players buried with what they put in them, `Treasure.to_saved`, `OwnTreasure.to_saved`), `sea_post` (the bottles players threw into the sea, still sailing, `SeaPost.to_saved`), `sky_post` (the sky lanterns with notes on their way, `SkyLanterns.to_saved`), `thanks` (what players thanked each other for, `Thanks.to_saved`), `place_names` (the names given to mountains, lakes and islands, `PlaceNames.to_saved`), `meteorites` (what fell from the sky in the last year, `Meteorites.to_saved`), `camps` (the day the last traveller's camp was laid and its record, `Camps.to_saved`), `wrecks` (the same of the last sunken boat); a server's world also has
`teams`, `fights`, `start` (the column newcomers come in at, [x, z]) and `next_player`; `own` is the number of the one whose world it is, 0 in a world given away. A chunk's record keeps its `spring` (`WorldData.spring`, from the clock's
`springs`): read a spring later, its records of what was gathered are cleared.
`players/<name>.json`: `position` and the parts of modules (`inventory`, `vitals`, `character`,
`knowledge`, `crafting` (the queue: `jobs`, `serial`, `paused`, `up_to` — the second of `ran` it was last worked on, `AwayWork`), `skills`, `finds` (how much is left until each thing found now and then, `Finds`), `melodies`
(the player's own list, `Music.to_saved`), `hands`), and, as a server writes it, the player's number `id`, their `name`
and when it was `saved`. `players/local.json` is the character of the one whose world it is, for single player and a
server alike, and says whose: `id`, `key` (their `Account.key`, a hash), `was` (their numbers of before;
[systems/network/identity.md](systems/network/identity.md) «The world's own character»); `players/aside_<n>.json` is a
character of theirs they did not go on with. `handed.json` (`at`, `saved`, `id`) marks a world given to another player as a
file and not played since (`WorldStore.mark_handed`). Chunks are `chunks/<cx>_<cz>.bin`, the map is
`map/<rx>_<rz>.bin`, the map of the caves in `map/cave_<rx>_<band>_<rz>.bin`, the markers and the way walked in `map/marks.json`, what teammates were passed
of the map in `map/passed.bin`, what was told on the screen in `map/notices.bin`; the map of a server's world lies the same way in `user://maps/<name>/`, with what was seen of strangers in `map/seen.bin`
(`MapKeeper`, [systems/saving.md](systems/saving.md)). `summary.json` (`WorldStore.summary_of`: seed, settings, mods, day, saved, played, id) is written
with `world.json` and moved after it, so the list of worlds does not parse every whole `world.json`; one older than
its `world.json` is not believed (audit DATA-106). `world.json.bak` is the `world.json` before the last save, opened when `world.json`
cannot be read. Conversions of old versions: [systems/saving.md](systems/saving.md).

**In more detail.** `plan/architecture/modding.md` (how mods are built; the history of the steps —
`plan/history/modding.md`), the mods' READMEs.
