# Mod "Tools and crafting"

A Russian copy: [README_RU.md](README_RU.md).

Bags for the back (a wicker satchel +8 cells, a leather bag +16, a canvas backpack +24: `wear_on: back`,
`bag_slots`) and quivers worn beside them (`quiver`: a wicker one for 30 arrows, one of hide for 60, a leather one for 90; `wear_on: quiver`,
`quiver_slots`, `quiver_of`; Hunting 3, 5, 7). Clothes of fiber made by hand (a woven hat, a straw hat whose shade takes `sun_guard` degrees of the sun's heat off, a grass cape, a fiber tunic, leg wraps, bast shoes: `wear_on`
head/body/legs/feet and `warmth`, how many degrees warmer one is in it) and warm clothes of hides and leather, sewn
with a needle at the workbench (a fur hat, a fur coat, leather trousers, mukluks, a leather hat, a leather vest, a
leather apron, sandals, moccasins, high boots); skates (`skates`: bone ones by hand at Crafting 2, iron ones at the anvil at Smithing 7) worn on the feet go `skate` times faster on the ice of frozen water and coast on, while on the ground one walks at `skate_land` of the pace; light clothes of cloth sewn the same way (`cloth_clothes`: a bandana, a hood,
a linen shirt, a kilt, linen trousers); jewellery worn only for its looks, no warmth (`jewellery`: shell beads, a string
of teeth, a bone amulet, a bracelet, a copper ring, a feather in the hair). A waterskin of leather: an empty one (`fills_to`)
is filled at fresh water, a full one (`drink`, `empties_to`, `holds` 60, drunk in gulps) is drunk from; at the sea it
fills with sea water (`fills_salty_to`), boiled fresh at a campfire (half boils off; in a clay pot, the `boiled_water`
bundle, a tenth, and salt is left). In winter, once all the water is ice (not drunk or filled through it, only at a hole), snow is
melted in a clay pot on a campfire into an empty waterskin (`snow_water`: 6 snow, clean water). Rain catchers set down under the open sky fill with rain (`rain_water`): a hide
on posts (`rain_catcher`, holds more) and a barrel (`rain_barrel`, one cell). A well (`well`, 2×2) never runs dry: with a
bucket in the bag (`draws_with`) a tap there drinks one's fill and tops up every vessel; the bucket holds 200. Bedding (a grass mat, a fur
sleeping bag: placed on the ground like stations, `prop: bed`, `bedroll`; a touch lies down in it and sleeps, and then
`bedding` — in sleep one rests that many times faster). Tents (hide, canvas; `shelter`): set down and folded back like
bedding; the body in one is under a roof (no rain or snow wets it, warmer, sleep faster on its hay), it hides the
sleeper, and it is no place to come back at. A weather vane (`vane`, one cell) turns its arrow to where the wind
comes from; a touch tells the wind and warns of a downpour, thunderstorm, hail or blizzard about half a day ahead. Garden decor: a wind
chime (`chime`, one cell) swings its tubes in the wind and rings softly, heard only near it, the more often the harder it
blows; a sundial (`sundial`, 2×2, never turned) casts a shadow that follows the sun, and a touch tells the hour. Training: a straw
target (2×2) takes shots of a bow, a sling or a spear, and a straw dummy (one cell) blows of a weapon or the fists; both
teach Hunting at half a beast's points up to level 4 (`trains`, `train.share`, `train.until`); arrows and stones stick in
the target (`target`, up to 6) till a touch takes them back. A scarecrow
(`scares_birds`, 2×2) keeps the crows off the ripe beds round it. Fireflies in a jar (`firefly_jar`): the glass jar of the mushroom lamp swung on a calm spring or summer night where fireflies fly catches some (`catches_to`, `catch_chance`); they blink a dim yellow-green light (`cold_light`, `blinks`) for two and a half game days, then fly off and leave the jar empty. Carved figurines (`figurines`): seven little beasts and people carved of a log with a knife, set on a table or on their shelf of three boards (`on_table`, `shelves`). Farming: a hoe (stone, copper, iron;
`tool: hoe`, `area` cells per swing) digs grass and earth into a bed, a watering can (an empty one is filled at fresh
water, a full one is `tool: can`, `durability` waterings, `empties_to`) waters a bed, a sickle (`tool: sickle`) reaps
ripe crops from several beds per swing. Stone, wooden, copper, bronze, iron and steel axe, pickaxe, shovel, sword and scythe, torch and tar
torch, lantern, stations (workbench, kiln, forge, loom, potter's wheel, bloomery, anvil), chests, a clay pot and their recipes, a bundle per item: turn off the sword on the "New world" screen and there will be no swords in the world,
turn off the whole mod and the world is left with bare hands: one can dig soft ground, break branches and twist
a rope, but not chop trees or put things into a chest. Before, all this lay in core
(`content/core`), and the models of things on the ground and of stations were drawn by the client's code.

## What is in the folder

```
content/tools/
  mod.yaml                      id: tools, title, version, api
  axe/ pickaxe/ shovel/ sword/ knife/ spear/ sling/ leather_sling/ bow/ composite_bow/ needle/ scythe/ fishing_rod/ ice_fishing/ torch/ tar_torch/ lantern/
  candle/ workbench/ kiln/ forge/ loom/ potters_wheel/ drying_rack/ bloomery/ anvil/ chest/ big_chest/
  bellows/                      set beside a forge or a bloomery: work there faster, its charcoal lasts longer (`blows`)
  compass/                      kept in the bag: own things and land stay at the minimap's edge, the north shown (`compass`)
  weather_vane/                  a pole on one cell: its arrow turns to the wind, a touch tells the wind and a storm about half a day ahead (`vane`)
  banner/                       team banners: a cloth 16×12 on a pole, a great one 24×16, a wall flag 12×8 on a rod; set down on land claimed, painted like canvases, blowing out with the wind (`banner`, `banner_hoist`)
  wind_chime/                   a post with copper tubes on one cell: they swing in the wind and ring nearby (`chime`, `chime.calm`, `chime.gale`)
  grapple/                      a rope with a grappling hook: a tap throws it onto a cliff's edge up to 4 cells, it hangs and is climbed as a ladder (`rope`, `rope.reach`)
  long_rope/                    a rope with an iron hook, 16 cells: hung from the edge one stands at, slid down fast (`rope.down`)
  zip_line/                     three posts and a rope of 48 cells strung between two of them, ridden by hand (`zip_high`, `zip`)
  rope_arrow/                   an arrow that carries the end of a zip line's rope over a gorge (`sticks_as`)
  kite/                         in the hand, a tap launches it: it flies downwind, higher in a stronger wind, falls in still air (`kite_*`)
  sky_lantern/                  three paper lanterns let go into the sky: they rise, go with the wind and burn out; one with a note comes down
                                far off to be found (`sky_*`)
  sundial/                      a stone dial on 2×2: its shadow follows the sun, a touch tells the hour (`sundial`)
  floating_lantern/             a candle in a cloth shade on a raft, made in summer: set down only on open water, it bobs and
                                glows (`floats`, `glow_inside`), burns out and is gone, goes out when the water freezes
  training/                     a straw target (2×2) and a straw dummy (one cell) that teach Hunting (`trains`, `target`)
  figurines/                    carved figurines of a log (Crafting 1-7) and a shelf that bears one on each of its three boards (`shelves`)
  scarecrow/                    on 2×2, farming 2: the crows that peck the ripe beds keep off those within 8 cells (`scares_birds`)
  bell/                         set down, a touch rings it: heard far (`bell.reach`), the team sees it on the minimap (`bell.call`)
  wicker_bag/ leather_bag/ canvas_backpack/
  quiver/                       three quivers: arrows go into them by themselves and take no room in the bag (`quiver_slots`)
  fiber_clothes/ hide_clothes/ cloth_clothes/ jewellery/   things worn: `wear_on`, `warmth`, pictures in sprites/worn/
  bear_cloak/                   Hunting 8: the warmest thing worn on the body, of two bears' hides, the bear's head its hood (`<look>_hood.png`)
  bedding/                      a grass mat and a fur sleeping bag (`bedding`)
  tent/                         a hide tent and a canvas tent on 2×2 (`shelter`: a roof over the body in it, a bed on its hay, no respawn)
  waterskin/                    an empty, a full and a salty waterskin (`fills_to`, `drink`, `fills_salty_to`)
  hoe/ sickle/ watering_can/    farming: hoe, sickle, watering can
  whetstone/                    a stone rubbed flat with sand by hand: kept in the bag, it makes worn blades and points keen
                                again anywhere, twenty times (`sharpens` — the classes of tools it takes), grinding a fifth
                                of what it gives back off them (`sharpen_loss`) till a workbench mends them whole; not glass (`brittle`)
  boiled_water/ rain_catcher/ rain_barrel/ well/   water: sea water boiled in a pot, rain catchers, a well and a bucket
  snow_water/                   snow (6) melted in a pot on a campfire into an empty waterskin
  drip_barrel/                  farming 3: a barrel on a stand that waters the sown beds within 2 cells once a day (`drips`, `drip_water`); rain or a bucket fills it
  boats/                        a raft (by hand from logs and rope) and a boat with oars (at the workbench): `vessel`, `oars`
  trap/                         a live trap (by hand from branches and rope): the bait in it calls an animal (`trap`), the caught one is a live item (`alive`)
  fish_trap/                    a fish trap (by hand from branches and rope, fishing 2): set on the bottom of water a cell deep (`in_water`), it calls fish (`fish_trap.chance`), more often with bait (`fish_trap.bait`), holds three fresh (`fish_trap.holds`, `keeps`)
  leister/                      a fish spear (by hand from branches, bone and cord): thrust at a fish in the shallows or up in a leap (tool class `leister`, `reach`, a creature's `speared`), docs/systems/wildlife/rules.md «A leister»
  crayfish_trap/                a crayfish trap (by hand from branches and rope, fishing 3): set on the bottom of fresh water a cell deep, crayfish crawl in at night (`night_catch.item`), more with bait (`night_catch.bait`); boiled crayfish and crayfish soup in a pot on a campfire
  snare/                        a bird snare (by hand from branches and rope, hunting 2): a picky trap (`trap_picky`) that calls only the birds whose `trap_in` names it, with their `trap_bait` (berries for the black grouse, grain or flatbread for the duck); the caught bird dies in the noose and lies in it as a hunt's body
  pit_trap/                     the cover of a pit for large beasts (by hand from branches and grass, hunting 4): laid over a pit dug 3×3 and two deep; the beast that treads on it falls in and is held a game day
  big_snare/                    a big snare (by hand from branches and rope, hunting 3): holds a deer, a boar or a wolf by the leg for a while, a bear half a minute; set again by laying bait into it
  stairs/ door/ window/ hatch/ ladder/ fence/   building: a staircase, doors 1×2, 2×2, 2×3, 3×3, windows 1×1, 1×2, 2×1, 2×2, 3×2,
                                hatches 1×1 and 2×2, a ladder, a fence with a wicket and a gate
  furniture/ fireplace/         furniture (tables, stools, chairs, benches, beds, cupboards, bookcases, shelves, a safe, a barrel, a brine
                                tub, rugs and hides, a brick stove, a wreath for a door), a fireplace
  signs/                        a sign, a signpost and a notice board (their text is written by a touch)
  notes/                        a note of one's own (`note.to`, `note`) and two boards for the notes of anyone passing (`note.spots`)
  paintings/                    canvases 8×8, 16×8, 8×16, 16×16, 32×16, 16×24, 32×24, 48×32, 32×48, 64×40 (cloth and planks at the workbench), made
                                with a picture (`canvas.picture`), hung on a wall and painted at a touch with the dyes' shades
                                (`canvas.width`, `canvas.height`, `canvas.at`, `canvas.frames`; the dyes are spent)
  mirrors/                      mirrors hung on a wall (bronze, silver, glass): a figure in front is seen in the glass (`mirror`,
                                `mirror.round`, `mirror.tint`), a touch changes the hair and the face (a new hair colour takes a dye)
  obsidian/                     a volcano's glass ("Resources" → "Volcanic rock") at the workbench, Crafting 4: a knife and a sword with
                                obsidian blades, stronger than steel and worn out fifteen times sooner, mended with a piece of it,
                                and a round black mirror
  sulfur_light/                 lights of volcanic sulphur, their flame blue (`flame_tint`): a torch (12 minutes) by hand, Crafting 2, a
                                lantern at the workbench, Crafting 4; the empty lantern takes sulphur only (`refill_with`)
  ivory/                        a mammoth's tusk ("Resources" → "Snow"): the steel tools and sword with an ivory handle, wearing twice as
                                long, at the anvil (Smithing 9), a flute with a soft voice of its own (`instrument.sound`), figurines for a
                                table, and an arch of two tusks walked under (`arch`)
  ice_carving/                  a glacier's blue ice cut with a knife, it never melts: a lantern whose candle burns twice as long
                                (`glow_inside`, `refill_with`), three sculptures for the yard, berries in ice that cool a hot body (`chills`)
  rubber/                       a cup hung on a hevea's trunk ("Plants" ceiba/), into which its sap runs in a day (`taps`, `tap_days`); the sap
                                smoked over a campfire into rubber; rubber boots for shallow water and bogs (`wade_walk`, `rain_guard`) and a
                                ball kicked about by whoever runs into it (`ball`), at the workbench (Crafting 4)
  kapok/                        the fluff of a ceiba's pods, sewn into a feather bed laid on the floor (`bedding` 3) and a swimming vest that
                                keeps one afloat (`buoys`); it also stuffs the "Furniture" pillow
  mahogany/                     red planks of a mahogany's log, a rocking chair (`seat` 3), a canopy bed (`bedding` 3.5, over a feather bed),
                                a grandfather clock that tells the time by night too and strikes the hours (`strikes`), a canoe, a
                                third faster than the boat and with half its cargo; at the workbench (Crafting 6-8)
  music_box/                    a box for a table that plays a melody once each time it is wound up, the player's own too (`music_box`), at the
                                workbench (Crafting 9)
  board_games/                  a game table and a board for any table, draughts and chess for two on them (`board_game`);
                                a card table and a pack of cards for any table, durak for two to six (`card_game`)
  wicker_furniture/             an armchair (`seat` 3) and a folding screen woven by hand of branches and fiber, the cloth on them dyed
                                in a vat (Gathering 5 and 7)
  carved_wood/                  a carved door 1×2 and 2×2 and carved shutters for a window of any size (`shutters`), each with the sun, a
                                branch or lozenges, the wood dyed and the carving left light; at the workbench (Chopping 7)
  carved_pole/                  a whole log with the heads of one to three beasts carved on it, painted or bare, picked at a tap
                                (`carvings`; Chopping 9)
  stone_statue/                 a beast met, life-size in stone on a plinth, picked at a tap (three stones)
  mosaic/                       tiles of cut stone laid into the top of any floor, level with it (`mosaic`; 1×1, 2×2, 4×4), and pebbles of
                                eight stones their patterns are laid of (`pebbles`); at the workbench with a pickaxe (Digging 6)
  aquarium/                     three aquariums live fish are let into (`tank`, `tank.most`, `tank.room`)
  soapstone/                    soapstone of the stony tundra: a stove that burns three days full and warms half a day more with the fire
                                out (`fire.keeps_heat`), a lamp of fat that warms a little beside it (`heats`), enough for a tent
  woven_rugs/                   rugs woven of cloth on the loom (2×1, 3×2, 4×3, a runner 4×1; the 2×2 rug is the furniture one), made
                                with a pattern, lying on the floor and painted at a touch like a canvas (`canvas.fringe`); tapped onto
                                the side of a wall in the build mode they hang there (`hangs_as`, the twin `<rug>_hung` with `lies_as`)
  gold_pan/                     a pan of wood or copper: river sand washed for grains of gold (`pans`)
  shield/                       shields of wicker, wood and metal, held up before the body (`guard`)
  fire_arrow/                   arrows with a tarred rag that burn as they fly and light what they hit (`shot.burning`)
  shears/                       metal shears: twice the wool a knife takes
  spinning_wheel/               yarn and thread faster and more of them than by hand
  snowshoes/ tarred_cloak/      worn against deep snow (`snow_walk`) and rain (`rain_guard`)
  gems/ precious/               jewellery with gems; rings, a circlet, pendants of gold, silver, amber and crystal
  oil_lamp/ glow_lamp/          a clay lamp refilled with fat; a jar of glowing mushrooms or fireflies, cold light
  greenhouse/                   glass over beds, on 4×4: crops live through the winter under it (`greenhouse`)
  cellar_bin/                   a bin plastered with clay: food in it keeps longer than in a chest (`keeps`)
  instruments/                  musical instruments and the melodies every character knows (docs/systems/audio.md)
  books/                        a blank book written, drawn in and put on a bookcase (`writes_to`)
  cache/                        a little chest buried by its owner, which becomes a map of the place (`buries_to`)
  meteorite/                    things of the metal of a stone fallen from the sky: a knife, a lamp, a singing bowl
  camps/                        the camps travellers left, far from the start (docs/systems/camps.md)
  boundary_post/                the post that claims land for its owner and their team (`claims`)
  tableware/                    things set on a table (a jug, mugs, bread, a vase, a candlestick lit by a tap: `on_table`, `top_light`)
                                a bundle per item:
    bundle.yaml                 title
    data/items.yaml             the item(s): a tool (tool, power, swing, reach, durability, repair) or a station (prop)
    data/recipes.yaml           its recipes; the axe also has the planks and deck boards of "Materials", the kiln has brick and charcoal, the forge a copper ingot,
                                the potter's wheel a raw pot and its firing in the kiln, the tar torch its own bundle (the plain torch
                                does not depend on cloth and tar)
    data/sounds.yaml            the sword has a swing (swish), the scythe has mowing (mow)
    sounds/<name>.wav           those sounds (<name>_1.wav, _2.wav... for variants)
    data/starts.yaml            the chest has: a patch of core's start (camp+) — a chest at the spawn point of a new world
    sprites/held/<sprite>.png   how the tool lies in the character's hands (a sheet of frames, see the README of core)
    sprites/worn/<look>.png     how a thing worn looks on the figure (`look`; <look>/<build>_<figure>.png for other bodies)
    models/<model>.png          the voxel model of the item on the ground or of the station
    icons/<icon>.png            the picture in the bag
    lang/<code>.yaml            the bundle's phrases (titles and descriptions of its records), a file per language
  lang/                         the mod's own phrases (its title)
  README.md                     this file
```

## Models of things: PNG slices

A model is a picture of square slices in a row, one per level from bottom to top; a slice's width equals the
picture's height (16 for a thing on the ground, 16 for a station of 2×2 cells; each cell is 8 voxels).
A slice's pixel is a voxel in that place (x to the right, z down), the pixel's color is the voxel's color, transparent is
empty, semi-transparent (alpha 128) is foliage tinted by the season. For a thing on the ground the middle of the
slice is its center, for a station the slice's corner is the north-west corner of its cells, the front faces south. A model
can be drawn in any editor; any size will do as long as the slices are square.

The prototype's models are drawn by code (`tools/art/voxels/voxel_art.gd`) and written into the mods by the command
`godot --headless --path . --script res://tools/art/make_models.gd -- [model ...]` (without names —
all of them; a hand-drawn model is overwritten, so name what to redo).

## How it works

- The engine knows the work in the world of thirteen `tool` classes (axe, pickaxe, shovel, sword, scythe, hoe, sickle, can — a watering can, rod — a fishing rod, leister — a fish spear, net — an insect net, pan — a gold pan, ice — an ice pick or auger that cuts holes in frozen water for winter fishing, its own `lure` making a winter rod bite better: what is
  dug, chopped and fished with what is in `src/shared/content/tools.gd`); any other class (hammer) is for recipes and stations, in the world
  it is like hands. A knife (knife) in the world is also like hands, but, like a sword, it first strikes the animal in front of one (`Tools.hunts`; other hands only an animal at point-blank range),
  and in the bag it butchers carcasses (the "Butcher a carcass" recipe of the "Animals" mod asks for the class knife). A needle (needle) in the world
  does nothing, in the bag it sews leather (a leather sling); the bone one is carved with a knife, the metal ones (copper,
  bronze, iron, steel: four from a bar) last longer and are mended with their bar. A strike at an animal
  takes the tool's `power` off it (hands — 1). A spear (spear), a sling (sling) and a bow (bow) with `range` (in cells)
  shoot: the action button — where the character looks, a touch on the ground — where it was touched; `ammo` is with what
  (one from the bag per shot; without it the weapon itself is thrown). What is shot lies where it fell. The item class `prop` is also an open word (workbench, kiln, forge, chest), and what the item does
  is told by flags: `storage: 16` — stores things (a chest), `repairs: true` — things are repaired at it (the workbench), `fire: true` —
  burns (the campfire; `fire.most` is how many seconds of fuel fit in it, `fire.start` how many a new one has,
  without them it burns forever), `serves` — replaces the named stations, `place_tool` — is placed with a tool of this class
  in the bag. An item with `sharpens` (tool classes) is a whetstone: a worn tool of the bag made keen with it needs no
  station. A new station of another mod is data alone; with `serves: [tools:workbench]` everything that
  is done at the workbench is done at it.
- A recipe, besides what it spends (`needs`), can require tool classes (`tools: [axe]`, as with planks: one of each in
  the bag, not spent) with wear per product (`wear: 1`; a vessel such as the clay pot or the crucible is a tool of its
  own class, `pot`, `crucible`, with no `durability`, so it never wears), give a by-product with a chance (`also: [{item: chips, count: 1, chance: 0.5}]`) and name its
  work (`process`: `craft`, `refine` — planks, `smelt` — brick, charcoal, ingot, `cook`). All the recipes with
  these fields are in `docs/generated/content-recipes.md`.
- The chest at the spawn point is placed by the start of a new world (`content/core/data/starts.yaml`, the record
  `core:default`): the chest bundle appends it to the camp by the patch `camp+`. Turn off the chest and a new world
  will begin with one campfire.
- What a bundle needs is derived from the links of its recipes: `at: workbench` is the workbench bundle (without it
  a pickaxe cannot be made, and its bundle is turned off with the note "needs “Workbench”"), branch, log, flint,
  stone and clay are "Resources" (`resources:`), rope, planks and brick are "Materials" (`materials:`).
  The recipes of planks, brick, charcoal and ingot lie with the axe, kiln and forge, because they are made with them and at them;
  the flatbread of "Plants" is baked in the kiln, so the spikelet bundle requires the kiln bundle.
- Chains as in Terraria: raw material → material → item. Log → planks → wooden pickaxe, shovel, sword,
  scythe; flint and branch with rope → stone ones; clay → brick → forge; log → charcoal (kiln); copper
  ore (pickaxe) and charcoal → copper ingot (forge) → copper axe, pickaxe, shovel, sword and scythe from ingots
  and planks at the workbench (power 3, a faster swing, durability 900, the pickaxe 1050, repaired with an ingot); tin ore (copper
  pickaxe) → tin ingot, copper + tin in a crucible → bronze → bronze tools (power 4 — for iron
  ore, durability 1500, the pickaxe 1650); iron ore (bronze pickaxe) → bloom (bloomery) → iron ingot
  (forge) → anvil (workbench) → iron tools at the anvil (power 5, durability 2400); iron with
  charcoal in a crucible (bloomery) → steel → steel tools at the anvil (power 6, durability 3600; the powers are the
  axe's, pickaxe's and sword's, a shovel and a scythe take less);
  the recipes of tin, bronze, iron and steel are in "Materials", with the ingots themselves.
- A torch (`torch/`) is tied by hand from a branch and two fibers. In either hand it shines in the dark (the field
  `light` — by how many world units), keeps away animals that fear fire (`scares` — by how many
  world units; the same with the campfire, fireplace, candle and lantern), and is used up like food or fuel: in a stack (up to 5) they lie whole,
  one taken in hand burns for 6 minutes (`burns` — seconds; `durability` is not allowed on a shining item, it does not
  wear out and is not repaired), when burnt out it vanishes from the stack and the next one lights; one put away from the hand
  waits with what it has left (a bar on the hand, time in the bag; 20 s before the end of the last — "burning out");
  swimming, one holds it above the water; with the "Place" button in the bag it is put on the cell in front, where it
  burns its time out (a candle and a lantern likewise), a touch takes it back with what is left; two torches, one in each hand, shine farther and both burn; the fire burns at the brightest point of its sheet in the hand. Without a torch there is only a faint
  glow around the player at night.
- A new tool: its own folder with `bundle.yaml`, an entry in `data/items.yaml` with `tool`, `sprite` and
  `anim` (the character's work from `content/core/sprites/player.yaml`), a sheet `sprites/held/<sprite>.png`,
  a model `models/<model>.png`, a picture `icons/<icon>.png` and a recipe. The tool class is any word:
  `tool: knife` is a knife for recipes (`tools: [knife]`), in the world it is like hands; knives of different mods fit
  one recipe. In a world with no knife at all a recipe with a knife is not shown.
- A new station: an item with the class `prop` (`prop: loom`), flags (what it stores, whether it burns, whether things are repaired
  at it, which stations it replaces, with which tool it is placed), a model of 2×2 cells and a recipe, and
  the recipes made at it name it in `at`:

  ```yaml
  - id: loom
    title: "[tools.items.loom]"   # a key; "Loom" is in lang/en.yaml, the Russian one in lang/ru.yaml
    era: core:bone_leather
    weight: 14.0
    stack: 1
    model: loom
    icon: loom
    prop: loom
    # serves: [tools:workbench]   # optional: everything that is done at the workbench is done at it too
  ```
- The kind an item is sorted by in the bag and the craft tab (tools, stations, materials, food, healing, light,
  clothes and bags, construction, blocks, furniture, planting, decor) is derived from what it does (`Items.category`):
  a thing set down is a part of a building (a door, window, fence, hatch, ladder, stairs, the boundary post),
  furniture (what stores, is sat or slept on or bears things: chests, beds, tables), decor (other `furniture: true`
  things, what is set on a table or hung on a door) or else a station. Where the fields do not tell, `category`
  says it (the trap is a station, the bookcases furniture); `tab_icon: true` makes the item's picture stand for its
  kind on the tabs.
- A new recipe or a second way to the same item is one more entry of `data/recipes.yaml` (this is how
  alternatives are made, rather than exceptions in the code):

  ```yaml
  - id: cloth
    title: "[tools.recipes.cloth]"
    makes: cloth
    count: 1
    needs: {resources:fiber: 4}
    at: loom
    tools: [knife]                  # a tool class in the bag, one of each
    wear: 1                         # the tools' wear per product
    also: [{item: resources:fiber, count: 1, chance: 0.25}]   # a by-product
    process: craft
    time: 4
  ```

  The era of the recipe and the item is derived by itself (the README of core, "How to add an era").
- The check: `godot --headless --path . --script res://tools/validate.gd` (fields, links, sheets and models
  in place, each bundle alone, the graph: everything reachable from the start, no dead ends and cycles),
  `tests/progress_test.gd` (all recipes reachable in a new world), the reports
  `godot --headless --path . --script res://tools/content_report.gd` (the recipe will appear in
  `docs/generated/content-recipes.md`).
