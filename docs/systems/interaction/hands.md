# Digging, felling, rafts

Part of [Hands and the world: digging, building, chopping, mowing, gathering](../interaction.md). Felling, the rules of the hands, rafts and boats.

- `src/shared/game/hands/felling.gd` — felling a tree: the trunk above the cut and its crown go, logs, twigs and
  seeds lie along the line of the fall (`Felling.fell`, called by `chop`), and of a fruit tree some of the ripe
  fruit it still had (`FRUIT_FALLS`). A piece of wood lying in the woods
  (`Growth.piece_look`) is chopped up in half its species' blows: its log cell goes, the logs and twigs its kind
  gives (TreeLooks `pieces`: `logs`, `twigs`) lie along it (`Felling.cut_piece`). A species with `hardness` (mahogany 5)
  falls only to an axe of that power (`Tools.can_fell`, `ActionsGather.too_hard`): a weaker blow says the least axe that
  does, `[needs_this_or_better]`, the pointer `[too_hard_n2]`; its young trees fall to any.
- `src/shared/game/player/finds.gd` — what is found now and then, without the long unlucky runs (decision 240): for each such
  thing the character remembers how much is left until the next one, in averages (`Character.finds`, `Finds.left`). A
  try takes its chance off the number; at zero the thing is found and a new number from 0 to `MOST` (2) is drawn. So the
  average is what the chance says, and no wait is longer than two averages: flint in dirt (0.15) by the 14th cell,
  lodestone (0.01) by the 200th. It decides a material's `bonus` and `finds` (`dig`), the `finds` of wild plants
  (`mow`, `Plants.harvest`'s `found`), the seeds under a felled tree (`seed_chance`, `Felling.fell`'s `found`) and what a
  pan washes out (`pan_wash`; one the bag has no room for comes with the next wash, `lost`). The number goes with the
  item, whatever it is looked for in; a try where it cannot come (`found_here`, a stretch of river that gave its gold)
  does not count, and a chance raised by a skill just counts for more. A new thing of this kind is rolled by
  `who.finds.found(id, chance)`, never by `Dice.unit()`. Rolled as ever: bites and hunting, treasure, illnesses, the
  insect net, a skill's extra piece, a plant's own `gives`, a tree a storm blew over. Saved in the player's record as
  `finds`, not told the client; a record without a number draws it at the first try.
- Deposits — what lies open on the ground of volcanic land and of the cold lands ("Resources" `volcanic/`, `snow/`) and
  is broken off with a tool (decision 239): a custom plant with `breaks_to` (item → how many), lying where its `on`, `cover`, `clumps` and
  `near_water` or its groups say (`fresh_water`: by hot springs and lakes, not by the sea), in its `biomes`, on rock too (`Grass.rock_ground`: basalt
  the world grew; bare stone has none, no plant grows on it). `deposit_at` tells the one on a cell, looked for only on the
  grounds of the lands that have one (`Grass.deposit_ground`); one with `winter` off (golden root) is not there in winter,
  neither to the eye nor to the shovel (`in_season`). Its `dig` and `hardness` are a cell's, the class of tool and the
  least power that takes it (`Tools.can_break`; `works` and `dug_record` answer for a cell with one or without); any
  other tool takes neither it nor the ground under it and is told the weakest that does (`Tools.lacking`, `least_of`).
  Broken off it gives its things (`_deposit_gives`, now and then one more by the digging skill) and the ground stays,
  its turf "" until spring (`WorldCells.spring_reset`), when it lies there again; levelled by a blueprint the two go
  together. Grass round one is cut and the deposit stays (`can_mow`); the ground under one is not tilled, sown or planted (`can_till`, `bare_spot`, `can_root`) nor trodden into a path (`wear`). Ground opened from above has none until spring (`_lay_bare`: a pit in basalt would turn up another every few
  cells), a block somebody laid never. The action button goes for one in reach before the ground round it
  (`dig_targets` with `n`). The tools (the user's ask, 2026-12-22: high-level ones): basalt and sulphur an iron
  pickaxe, ash and pumice an iron shovel (ground of a shovel harder than `Tools.SOFT` comes to no hand and no pickaxe),
  obsidian a steel pickaxe, in the walls of a lava cave too; a mammoth's tusks and soapstone an iron pickaxe (the tusk in
  a glacier's ice a steel one: the ice's `finds`, `found.power`), golden root an iron shovel. One with `on_map` stays on the player's
  map once seen ([maps](../ui/maps-settings-debug.md), `Deposits`). Tests: `volcanic_test.gd`,
  `northern_test.gd`.
- Wild plants of bare ground (a cactus on sand, morels on an old burn, fireweed on a greening one, reeds and mint on clay
  by the water): `can_mow` lets what mows (hands, a sword, a sickle, a scythe) cut the plant itself where the ground has no `mow`
  (`wild_on`), the ground stays with its turf "" until spring; the next blow of the hand digs it. Ground opened from above or
  laid by hand turns up none until spring (`_lay_bare`), the next stage of a burn begins unpicked (`_scorch_back`). A new
  wild plant with `gives` is tried on its own ground by `wild_plants_test.gd`.
- What the gem caves give (backlog 2х item 4; which cave lies where:
  [world-generation.md](../world-generation.md)): the druses on their floors, broken with an iron pickaxe, the ruby's
  with a steel one (the materials' `hardness` 5 and 6), each a stone that is set down again as a glowing druse. The
  stones and their caves are in bundles older worlds have (`content/resources/caves/`, `content/biomes/crystal_cave/`), what
  is made of them, ornaments alone, in `content/tools/gems/`: each glows faintly round the one wearing it in its stone's
  colour, as the crystal pendant does (`worn_light`, `cold_light`). Tests: `gem_caves_test.gd`.
- What the jungle gives (backlog 2х item 3; the trees in "Plants" `ceiba/`, the cocoa in `banana/`, bundles older worlds have, so
  they grow there in the land not walked yet; what is made of it in `content/plants/cocoa/`, `content/tools/rubber/`, `content/tools/kapok/`,
  `content/tools/mahogany/`): cocoa pods off a bush with a trunk (`Bushes`, ripe in summer and autumn, dug up with a shovel to plant at home),
  kapok shelled out of the ceiba's pods, mahogany's own logs, and the sap of a hevea. `src/shared/game/placed/taps.gd` — a cup (an
  item's `taps`) hung on the trunk of a grown tree whose species has `sap`, one a tree, by who has a knife: `tap_days` of the
  game fill it, near or far (the clock's days, looked at every `EVERY` 2 s), a tap takes the whole portions out
  (`Placed.take_sap`, the request `prop_pluck`, the land's right «harvest»), the tree is not hurt; the cup of a tree felled or
  walled in falls to the ground. How it hangs: [crafting/placed.md](../crafting/placed.md). Tests: `jungle_test.gd`.
- `src/shared/game/hands/world_actions.gd` — the rules of the hands: `dig` / `dig_at`, `place_at` / `can_place`,
  `chop`, `fell`, `mow` / `mow_swing`, `act_in_front`, `place_in_front`, `swing_air`, gathering from bushes
  and trees (bare hands shake a tree, backlog 2г.2: its species' `shake` [least, most] things fall off the
  crown onto the ground on the shaker's side, `_fall_off`, not into the bag, and auto-pickup leaves them
  `SHAKEN_WAIT_MS` so they are seen falling, `_settling`; what falls is its ripe fruit first, as many as its
  `fruits` x the season's share (`Bushes.ripe_share`: `BERRY_AMOUNT`, in winter the record's `winter_fruit`), counted
  in `WorldData.tree_fruits`; then seeds in autumn,
  then twigs; a broadleaf crown in leaf outside winter drops an item that is `shaken_off` (a wasp nest,
  `plants/wasp_nest`) at its chance, signal `shaken_off` → `src/shared/game/beasts/wasps.gd`, a session step: after
  `Wasps.WAKE` the swarm flies at the nearest one within `CHASE` of the nest who is not swimming, slower than
  a walk, and stings one it reaches once in the item's `swarm.gap` (`swarm.hurt`, illness `swarm.stung`) for
  its `swarm.time`; the client draws its own copy, `src/client/game/wasps.gd` (owned by Props, flown by the
  same `Wasps.fly`), the crown's sway and the fall off the crown are `TreeHits.shake_by_hand` and
  `Props._drop_from`; ripe past
  `Trees.FRUIT_FALL_FROM` a species' `fruit_drop` a day falls by itself to lie under it, `drop_fruit` from `Storms`), the spring regrowth. Signals: `cell_changed`, `cells_set` (all cells of a felled tree:
  `cell_changed` goes only for the lowest one in a column, but the clients' copies of the world need all of
  them), `chunk_changed` (much of a chunk at once, a wood blown down: it is drawn and sent whole, instead of by cells),
  `looks_changed`, `drops_changed`, `taken`. One script, split by topic as a chain of inheritance
  (decision 168, like 145): each part extends the previous one and calls only itself and the earlier ones;
  outside, only `world_actions.gd` is known:
  `actions_base.gd` (state, the signal `cell_changed`, reach, `skilled`, `build_cell`, what the land's owner
  allows) ← `actions_gather.gd` (trees: `chop`, `fell`; gathering from bushes and trees — a fruit picked, shaken
  off, knocked off or fallen once the mornings there are frosty is its item's `frosted` one, `frosted(id, cell)` by
  `Warmth.frosty`: winter or the second half of autumn with the biome's clear dawn under `FROST`, the same for
  cranberries picked from under the snow in `mow`, backlog 2д.4 —, picking up from the
  ground (`pick_up`: the thing tapped first, then those lying close to it; a beast's body before the feet by the action button: `body_ahead`, `take_body`), the signals `looks_changed`, `grass_changed` (one grass cell cut short: the client redraws only it, first), `spores` (a puffball's puff), `drops_changed`, `taken`) ← `actions_fight.gd` (`swing_air`, `strike`,
  `shoot`) ← `actions_water.gd` (`drink`, `fish`, `water_ahead`; water behind rock is not met, neither by the button nor by a
  tap (the user's report 2026-12-23: in a tunnel under a lake a tap over the head drank): `WorldCells.open_water` passes over a
  lake whose bed is over the head, `roof_under_water` shuts the water off from a body with a roof no higher than its surface, and
  a tap (`water_tapped`, `ice_tapped` by `_water_met`) drinks only when the finger met the water or went through it to the face it met, never off
  a ceiling: a tunnel is dug up into the lake, which floods it and is swum out through; once all the water is frozen (`WorldCells.water_frozen`) it is not drunk or filled at (winter queue 2д item 3, pick «3Б»: while it still freezes, thin ice by open water is): `water_first`, `salty_ahead` and the tap's `water_tapped` pass over frozen columns (`frozen_at`; an open hole in the ice is water), and facing only ice (`frozen_ahead`) or tapping it (`ice_tapped`) with a hand that would drink or fill only says `[the_water_is_frozen]`: snow melts into a waterskin in a pot on a campfire (`tools/snow_water`); `pan_wash` — a gold pan held (a tool of class `pan`, role `dig`) facing a river's open unfrozen water within 2 cells (`pan_water`, `river_water`: the layout's RIVER, not a lake, swamp or the sea) or a tap on it (`pan_tapped`) washes for its `swing` seconds (anim `dig`, `wash` in the reply: the client splashes again at `Controls.WASH_SPLASHES`), front kind `pan`, `[wash_sand]`; each of its `pans` by its chance × (1 + Digging's `extra_chance`), its `pan.lode` also × 0.5 at the sea's level up to × 2 `pan.rise` cells over it and no more than `pan.spot` a day per 8×8 stretch (`_pan_found`, not saved; with no river only `[pan_in_a_river]`); `catch_fireflies` — an empty jar held (`catches_to`) where the fireflies fly (`fireflies_near`: `Clock.fireflies_out`, a calm spring or summer night, and grass, a bush or a crown within 2 cells, `WorldData.firefly_ground`, where the client draws them) swings after them, front kind `catch`, `[catch_fireflies]`, and `catch_chance` of the swings it becomes the full jar) ← `actions_dig.gd` (`dig_at`, `dig` — what lies on a volcano's ground, see «Deposits» below; a dug cell also gives the `root` of a plant on it (madder) and its material's `finds` (only from a cell the world grew, `WorldData.is_natural`, kept in the save), a find with `found.lands` only in those biomes (a kind of cave, `biomes:lava_cave`: in the rock round its halls, asked of the generator `actions.gen`, which only the server has), one with `found.below` (the fossils) only that many levels deep, under the sea's level or under the ground the world grew above, and one with `found.power` (obsidian) only under a tool of that power (`found_here`, `depth`, `WorldData.wild_top`); a cell of natural sand that breathes bubbles today gives its shellfish too (`Shellfish.at`, read before the cell is cleared: `src/shared/game/nature/shellfish.gd` — the wet sand within `WET` cells of the water at its level or a level below, never a cell `water_holds`; an item's `burrows` is the chance a day such a cell breathes with it, `burrows.by` the water, sea or fresh, `burrows.count` how many it gives; the roll is an integer hash of the cell and `Clock.day`, the same on the client, whose `src/client/game/clam_bubbles.gd`, owned by `Props`, looks over the sand round the player a few rows a frame and draws the pore and the bubbles of each breathing cell); a cell dug within `Treasure.NEAR` columns of a chest buried by an opened bottle (`WorldData.buried`, saved as "buried" of world.json), no deeper than `DEEP` under its column's top, brings it up full for whoever digs, map or not, and spends a map of that spot in their bag (`Treasure.dug`, `fill`: `loot_count` things by the `loot` shares, into the bag, or laid with its things beside it); `leave_ashes` — what a burnt-down fire leaves; `mow` (a plant's find whose item has `found.lands` comes only in those biomes, `found_here`: the seeds of white and red flowers); `in_season(ids, cell)` — the plants there now: none with `winter` off in winter, none with `after_rain` where `Clock.shroom_size` is 0, none with `autumn` where autumn's wave (`Clock.autumn_wave`) has not come; `tread(who)`, called by `Session.step_players` — a plant with `crush` on the grass cell a player steps onto is crushed: spores, `crush` seconds of visions, the hint `[spores_in_the_eyes]`, and the step wears the ground (`wear`: natural grass or moss open to the sky whose material has a `tread` counts the steps in `WorldData.wear`, fading over the path's `overgrow_days`; at half its `tread_steps` the grass is cut short, turf "", at all of them the top becomes the path material, `resources:path`, which remembers what it was; a walked path keeps fresh; sown cells and cells the player laid are not trodden; a body walks a material's `pace` quicker on it, `Body.ground_pace`); `flood_cells`, `_flood`: a cell dug next to water or under it opens a hollow that water fills at once to that water's top level (decision 214; no flowing water: every open cell joined to the dug one at that level or lower, the level raised to any higher water the hollow meets, lakes, rivers and the sea never sinking, the cells sent as any dug cell; things set down, bushes and ladders stay dry; what such a cell gives falls at the digger's feet; the water takes the kind of the water it came from (`_kind_beside`, `WorldCells.water_kind`: a river's, a swamp's, a bog's, the sea's, 0 a lake's), so it is of its colour, murk and surf, and the natural earth under it that water's bed (`_silt`: dark earth showed as a patch at a sandy river's bank); the lilies on it and the plants it brings to its banks (`near_water`) come only in spring (`_bare_banks`, turf ""); `fresh_water`: the sea's is salty, a lake's or a river's fresh, a pond poured alone fresh; made water without a kind, a pond's or an old save's, is asked by the natural water it joins, `_made_fresh`); `water_holds`: a cell whose hollow would take more than `FLOOD_MOST` (256) cells, or spill over other water lower down or off the kept world, is not dug, by hand, the button or a blueprint, with the hint `[water_would_flood_too_far]`) ←
  `actions_build.gd` (`place_at`, `can_place`, `plant`; roads, decision 210: a block whose material is `laid` — paving `materials:paving`, pace 1.25, building level 2, and a boardwalk `materials:boardwalk`, pace 1.2, building level 1, two of each from a block of cut stone or a plank at the workbench — is laid into the top of natural loose ground in place of it, not set on it, and only by the build mode's blueprint (the user's picks of 2026-12-16: a block of the palette, flat with no height; `place_at` and `can_place` refuse it): `lay_spot` takes a stroke's cell, the one under it (the stroke's cell is the air over the ground), the one over it or two under it (`reach` off for a blueprint: the builder walks), `can_lay` wants natural ground that lies in slopes (`Mat.can_slope`: grass, earth, a path, sand), not a road or a bed, open to the air, with no bush, tree, crop or thing; `lay_cell` keeps it natural (`WorldData.set_material`), so it keeps its slope and is never trodden into a path; dug, `dig` leaves earth in its place and gives the item back; `Tools.lays` tells a road item, see [plans.md](plans.md); a boardwalk nobody tends rots into earth, `Decay._rot_road`) ← `actions_farm.gd` (farming: `farm_at` — a touch with
  a hoe turns grass or earth into a bed `Mat.BED`, a touch with a full watering can waters the bed
  (`Mat.BED_WET` for `WET_DAYS`; the can is a tool of the class `can`, its waterings are its `durability`,
  when empty it becomes `empties_to`, a watering takes its `water_swing` seconds, a swing waters `area` beds as
  `farm_cells` lays them: the wooden can 1 bed and 10 waterings a fill, the copper 3 and 20, the iron 5 and 40), a ripe crop is reaped by hands and a sickle (`area` cells), a scythe
  only takes `mown`; hands do not dig a bed, a shovel does, and the crop is lost; `plant_at` for an item with
  `crop` sows on an empty bed, not in winter (its `sow_swing` seconds), or wild on grass or bare earth a hoe
  would till (`wild_crop`; `plant_spot` takes a free bed in front first): the ground stays, the record lives
  on it, a can and rain wet it like a bed, the crop keeps `WILD_QUALITY` (0.5) of its seed's quality, and when
  its sprout first grows on only `WILD_SPROUTS` (0.3) come up (`wild_sprouts`), the rest are lost; reaped or
  unripe in winter its record goes; a crop's `grows` says where its seeds go (`sown_on`, `_sow_fits`; the seeds of every
  wild plant but the corals (`grows: seafloor`, animals: never sown), 2026-12-16: the wild plant's `finds` give `<plant>_seeds`, sown into `sown_<plant>` whose four stages
  `tools/art/make_sown_art.gd` draws from the wild plant's picture): `water` on the surface of still water no deeper than
  its `water_depth` (`float_spot`: not the sea's or a river's; a water lily), `bare` on open ground other than grass
  and a bed (`bare_spot`: sand, stone; a cactus), both never watered, always wet and always coming up (`dry_crop`),
  the record kept while its water or bare ground stays (`_holds_crop`); `shade` on a bed or untilled ground under
  the crowns or at their edge (`Grass.shaded`; spores of mushrooms and moss); `field` (the rest) anywhere; the
  marks to sow never till before a `dry_crop`; Foliage draws a crop whose frame is wider than a card as one plant in the
  middle of its cell, and one sown on water flat on it; a wild water lily is picked off the water like a plant off
  the grass (`can_mow`, `Grass.floating`, the turf of the water cell says it was picked); an item with `fertilises` (compost, "Plants" `compost/`, ×1.5; droppings as they are, "Animals" `manure/`, ×1.25) is held like seeds and
  `plant_at` puts it on a bed not fertilised yet, or fertilised till the harvest by a weaker one, in any season (`can_feed`, `fertilise`): the record's sixth field is
  the pace (`fed_of`), the crop grows that many times faster until it is reaped (sowing keeps it, reaping takes it
  off, except after a crop with `leaves_fed` (peas: the bed stays fertilised at that pace); one with `feeds_for` (volcanic
  ash, "Resources" `volcanic/`) lasts that many harvests, the record's tenth field how many are left, the crop on it
  counted (`lasts_of`, `_left_by`), a giant one harvest of each of its beds; the nag on a green crop says «fertilised»);
  an item with `keeps_wet` (pumice) is put in a bed the same way (`feeds` tells either) and stays there for good: the
  bed keeps its water that many times longer, whatever wets it (`keeps_of`, the eleventh field; `wet_days`), ash or
  compost beside it; the client shows on such a bed the crumbs of each, the model `<model>_bed` of the item of
  its kind whose number is the bed's (`Props.show_fed`, `_crumbs_of`, `fed_item`: droppings light brown with straw, compost dark); the record's fields past the third are set by `_put`, which fills in those
  between as a bed nothing was done to has them (`PLAIN`) and leaves out the last ones that say only that; birds that peck (a creature's `pecks`, crows; Wildlife `_pecks`) come down on a ripe crop no scarecrow keeps (an item's `scares_birds` cells: "Tools" `scarecrow/`, the pumpkin scarecrow of "Plants" `pumpkin/`), `bird_bed` / `peckable`, and `peck` marks the record's eighth field, the share of the harvest gone (`pecked_of`), which `reap` takes off what it gives; a bed within the reach of a settled beehive gives its `hive.crop` share more (`pollen_at`, `docs/systems/crafting/placed.md`); giant crops (ideas 2г item 20): when a bed's
  crop ripens, each square of four ripe beds of it round it (2×2 in one chunk, one level, `_giant_fits`) rolls the
  crop's `giant_chance` (by the square and the day, `try_giant`) and the first that wins becomes its `giant` (a plant
  of kind `giant`): the four records get a seventh field, their part (`WorldData.GIANT_PARTS`, `giant_root` checks the
  four still hold together); Foliage draws the giant's frame once from the root over the middle of the four, a tap
  on any of them reaps all four for the giant's own `gives` (`giant_on`, `reap`); a ripe crop watered by a can or by the rain (`_grow_beds` gathers the rained-on beds, `cross(null, …)`) beside a ripe crop it crosses with (a plant's `crosses`, read both ways into `Plants.CROSSES`: the sown flowers' seven colours, backlog 2г item 32) rolls the pair's `chance` once a bed a day (`cross`: by the cell, the other's and the day, up to twice with the whole farming skill, `CROSS_SKILL`; `_crossed` keeps the day), and a win puts a sprout of the cross on a free bed of the eight round either (`cross_spot`), else its seeds (`cross_seed`) on the ground between the two, with (to the one watering) the line `[flowers_crossed_sprout]` or `[flowers_crossed_seed]`; the first seeds of such a crop in the bag open the book's article `crossing` (Notice); a greenhouse (an item with `greenhouse`, "Tools" `greenhouse/`, 4×4, set down over beds and taken back like a tent)
  keeps its square's crops through the winter: `under_glass` (`Placed.greenhouse_over`, by the role `greenhouses` of its index) is
  its `greenhouse` share of the pace in winter (sowing there is allowed), its `greenhouse_warm` in the warm seasons, and
  rain does not wet those beds; weeds (ideas 2г item 33, the plant of kind `weed`, `Plants.WEED`, "Plants" `weeds/`) come up by
  themselves on a bed, sown or not, at their `sprouts` a day in the warm seasons (`under_glass` of it under a greenhouse;
  the rule `Rules.weeds` turns it off), the record's ninth field the days they have grown (`weeds_of`,
  `_grow_weeds`), and slow its crop by their stage down to their `slows` (`weed_pace`); winter takes them, sowing and
  reaping leave them; bare hands or a hoe weed them (`can_weed`, `weed`, the action button's «weed», `weeds_with`; a ripe
  crop is reaped first): the grown ones give their `gives` (pulled weeds: compost at the bin, fibre by hand), the young ones
  nothing; beds water themselves (`auto_water`, thread «Придумать автополив грядок», 2026-12-18): a dry bed or wild crop
  (not one that needs no water) within `DITCH_REACH` (3) cells each way of fresh water whose top is at most `DITCH_BELOW` (2)
  levels under it is wet for `WET_DAYS` (longer with pumice in it; `by_ditch`: a ditch dug to a lake or a river fills by itself, `actions_dig.gd`;
  `_fresh_cell`: a ditch from the sea waters nothing, one from a river at the sea's level does, by the water's kind),
  else a drip barrel (a rain catcher whose item has `drips`, "Tools" `drip_barrel/`) within its `drips` cells, its
  ground's level or one up or down, gives a sown bed not ripe yet its `drip_water` (`_drip`, `water_changed`); a bed
  that found neither is looked at again only after `AUTO_RECHECK` days (`_auto_next`, a first look waits a share of it by
  the cell, so a world's beds are not all searched at once); it teaches no skill, and a flower watered so crosses as
  after rain; a bed reaped is sown again (`resow`, backlog 2и item 4): with a seed of its crop from the bag, else one of
  the harvest's `gives`, on a tilled bed the reaper may build on and where `can_sow` holds (no winter outside a
  greenhouse), the bed's fertiliser and weeds kept, every bed of a giant; no swing of its own, the farming points of a
  sowing; off when the player's `resow` is false (the setting «Пересевать при сборе», `resow`, told by request `resow`
  at the start and on a change, `Settings._tell_resow`; the unit tests' Who has it off); Foliage draws
  two or three cards of their frame between the crop's rows (`_weeds`, `WEED_SPOTS`); only its frame up to the eaves and standing on the ground is solid (`GREENHOUSE_SOLID`; the doorway, two whole cells wide, is walked through under its lintel), a body inside is roofed
  (`Character._roofed`); the client roofs its columns on the roof map (`RoofMap.cover`, no snow or rain there) and draws its
  panes as glass (`VoxelModel.glass`, PNG alpha `GLASS_ALPHA`, face flag `GLASS_VOXEL`: world.gdshader keeps `GLASS_SHOWN` of
  their texels in a fixed pattern of the picture's pixels and none in the sun's shadow); `front_farm` / `farm_in_front` — the same with the action
  button, `front_kind` «till», «water», «reap» (bare hands look for a crop to reap only when a chunk round the body
  has a field, `_fields_round`: the button's label asks four times a second); `step_fields` / `grow_fields` — a step of the session once per
  `FIELD_TICK` (the chunks of beds within `NEAR_FIELDS` chunks of a player every time, the others a share at a
  time through `Sweep`, all of them once in `FAR_FIELDS` s, each catching up the days since its last look and
  wet by a rain that fell since: GAME-10; `grow_fields` looks at every bed at once, for tests): rain `Clock.rain` ≥ `RAIN_WETS` wets beds under the open sky, a wet one dries after `WET_DAYS` (2 days; 4 with pumice in it), a
  crop on a wet bed grows in the warm seasons (`grow_days` days to ripe), in winter (unripe: a ripe one waits
  out the winter for the harvest, 2и item 5) and under a block it dies; in the last `Clock.FROST_WARN_DAYS` of autumn
  (`Clock.frost_soon`) `warn_frost` tells each player by day once a day `[frost_soon_reap]`; the stage is the picture's frame, its change sends `looks_changed`; the experience goes to the skill
  «Farming», role `farm`)
  ← `actions_nature.gd` (nature by itself, day by day in the warm seasons, decision 178, answers 1В and 2Б:
  `step_nature` — a step of the session, a row of a chunk's columns once per `NATURE_EVERY`, chunk after
  chunk; a chunk remembers how many warm days it has lived (`Chunk.grown`, saved; −1 — from today), and one
  that lags behind `Clock.warm_days` catches up in one pass with the chances of all the missed days (no more
  than a warm year); the chances are yearly, divided by the warm days of the world's year (`warm_year`: three
  seasons of `Clock.season_days`, `WARM_DAYS` by default; `chance_over`); `regrow_row`: bare
  natural earth next to grass grows over (the biome's `grass_back`, where the biome lays grass), a bush sets a
  like one beside it (the bush's `seeding`, `seed_reach`, `seed_tries`), a grown living tree drops a seed on open
  earth of the lattice with no trunks within its `seed_room` (the tree's `seeding`, `seed_reach`, `seed_tries`;
  all content data, the chances by record cached for the row) — a sapling (`sapling_of`: its own or one like it by
  the leaves; a bed's record `[sapling, days, 0, tree]`, the fourth field is the kind, `sapling_tree`) that
  grows like a planted one; `sprout_stumps` (decision 222, item 3): a stump left in the ground (one log on its foot,
  no lying piece, no young tree's) of a species with `stump_sprouts` (warm years; broadleaf, not palms, mangrove or
  deadwood) becomes a young tree of its kind in place (`place_young` + a young sapling record under it) that many
  warm years after the day nature first saw it a stump (`WorldData.tree_cut`, a `TREE_MAPS` record saved with the
  tree; stumps from felling, storms and fires alike); no room over it or no rooting ground — it waits;
  `grow_great`: a thick tree grown from a sapling becomes a great one (`Growth.GREAT`) the tree's `great_years` warm years
  after it became a tree (`WorldData.tree_age`, the day `grow_tree` noted), where its column has room for the higher
  trunk, else it waits; a great one gives half as many logs again (`Felling.fell`). The woods' undergrowth
  (`Growth.UNDERGROWTH`) waits while a tree stands within `SHADE` (6) columns (`ActionsFarm._in_shade`) and grows on as
  a planted sapling once they are felled;
  on occupied ground — as everywhere; `overgrow` at a chunk's first row: a trodden path nobody walked for its `overgrow_days` turns back into the ground it was, faded steps are forgotten)
  ← `actions_tame.gd` (taming from the hand, decision 178: `tended` — the animal in front within
  `TEND_REACH` whose kind has `tame_food`: a wild one if its food is in the hand, one's own tame one always;
  `tend_kind` — «feed», «shear», «milk», «stay», «follow»; `tend` (the kind's `tend_swing` seconds) with the action button before a blow: feeds (after
  `tame_feeds` feedings at most, by its trust, [bonds.md](../wildlife/bonds.md), the animal is the feeder's, `Animal.owner` = `Player.id`), shears with a knife
  (`Tools.shears`, once per `wool_days`, the item `wool`), with an empty hand or a non-weapon — «Stay» here
  (`Animal.stay`) or «Call»; a knife with no wool ready hits; someone else's tame animal is not hit
  (`ActionsFight._wound`); `step_herds` — a step of the session once per `HERD_EVERY`: a pair of tame animals
  of one owner left together (`HERD_REACH`), fed by hand within `FED_DAYS`, brings a young one once per
  `breed_days` (`Wildlife.breed`) while there are fewer than `herd` of them there; the live trap, answer 3В:
  a thing whose item has `trap` keeps bait like a chest; `step_traps` once per `TRAP_EVERY` with the chance
  `TRAP_LURE` calls the nearest wild animal within `trap` cells whose kind has `trapped` and eats from a hand
  what lies in it (`Animal.bait` — goes to it, looking at nothing else); one that reaches `TRAP_NEAR` eats one
  bait and sits in it as the item `trapped` (`_catch`, `Wildlife.take`), one that has not come within
  `TRAP_COME` leaves; a full one is left alone. A trap no player is within `SPAWN_REACH` of has no animals
  about (they live only near players), so there `step_far_traps` catches by chance over the clock's days since
  the last look (sleep and time away included): a kind its bait lures, on the ground of one of its biomes, is
  caught with the chance `1 − exp(−days / trap_days)` (rabbit: once a day on average; `trap_days` 0 never),
  eating one bait (`_put_in`). The biome under the trap comes from the layout (`trap_biome`, `WorldGen.biome_of`; for a trap in fresh water that of the land round it, `Wildlife.water_biome`), since a far trap's chunk is mostly forgotten (things set down do not keep one). A live item (`alive`, `released_kind`) in the hand is
  `tend_kind` «release», `release` lets it out a cell ahead, tame and its own (`Wildlife.release`). A fish trap
  (backlog 2б.13, item `fish_trap.chance`, set down `in_water`: `Placed.IN_WATER`, on the bottom of water a cell deep with
  air over it, `_wet`) is looked at in the same step (`step_fish_traps`): with its `fish_trap.bait` in it `FISH_LURE`,
  without `FISH_BARE` of the looks call the nearest fish (a swimmer with `catch`, `Fishing.catch_of`) within
  `fish_trap.chance` cells; one that gets within `TRAP_NEAR` stays in it as its `catch`, eating one bait (`_fish_put_in`),
  up to `fish_trap.holds` fish (`fish_in`); frozen over it calls none. Far from players `step_far_fish` catches a fish of
  the water's biome (`far_fish_kinds`, picked by school size `count`) with the chance `1 − exp(−days × present /
  mean)`, the mean `fish_trap.days` with bait, `FISH_BARE_DAYS` times it without; `keeps` 0 keeps its fish fresh.
  A crayfish trap (backlog 2г.17, item `night_catch.item`, also `in_water`; `Placed._set_down` refuses the sea's water,
  `world.sea`) needs no creature: `step_night_traps` counts the darkness since its last look (`dark_days`: the hours
  before `Clock.sunrise` and after `Clock.sunset`, at most `NIGHT_DAYS_MOST`) and draws a Poisson count with the mean
  `night_catch.mean` × nights; each catch eats one of `night_catch.bait` in it, or without bait comes `night_catch.bare` of the times,
  up to `night_catch.holds` (`night_in`); near players and far alike, never frozen over. Crayfish are boiled or made into
  soup in a pot on a campfire (`content/tools/crayfish_trap`).
  Which kinds a trap takes is `trap_takes`: a creature's `trap_in` names its trap ("" any plain one), its
  `trap_bait` lures it (else its `tame_food`, `trap_bait`). A trap for large beasts (`big_trap`) lures them the same way and holds one alive: [traps.md](../wildlife/traps.md). A bird snare (backlog 2в.8, item `trap_picky`) takes
  only the kinds naming it; one caught dies in the noose (`_snare_body`): its carcass lies at the snare's middle
  as a hunt's body (`body`, `tint`, `Wildlife.note_body`, `drops_changed`), and the snare is full while a body
  lies within `TRAP_NEAR` (`snared`). Far from players a swimmer (the duck) is caught only with water within the
  snare's reach, looked at while its chunk is kept and remembered by cell (`trap_by_water`))
  ← `actions_catch.gd` (the insect net, backlog 2г item 12, bundle `animals/insects`: the action button with a
  tool of class `net` in the hand, or a tap anywhere with it (`dig_at`, toward the cell), swings the net
  (`net_swing`, a swing's stamina, `NET_LEARN` of its time to Hunting): the nearest creature within `NET_REACH`
  in a cone in front (`_netted`) that some item with `insect` is caught off (`insect.of`, its `insect.tint`) goes
  into the bag as that item and leaves the world (`Wildlife.take`) not at the swing's start but as the net reaches it,
  `NET_REACHES` (half) of the swing later (`step_nets`, stepped with the animals; the bag is checked then); with none, a sweep over what is in front
  (`_sweep_place`: open water within `DRINK_REACH`, else a flower, else tall grass) rolls each insect living there
  (`insect.where`) in its `insect.seasons` and `insect.time` (day: daylight over `DAY_LIGHT`) by its
  `insect.chance`. An insect held lets go at the action button (`let_go`): one caught off a creature flies off as
  a wild one of its tint (`Wildlife.release`, no owner). Pinning them in a case is `Placed.tap_pin`; hanging a trophy fish on a trophy board, `Placed.tap_trophy`)
  ← `actions_leister.gd` (a fish spear, late game, item 6 of 2х, bundle `tools/leister`: with a tool of class `leister` in the hand the
  action button, or a tap on the water (`dig_at`), thrusts it at a fish in the shallows or in a leap (`thrust`), taken as its points
  come down, `step_thrusts`; the client outlines the fish it would go for, `src/client/input/work/fish_aim.gd`; the rules
  are in [wildlife/rules.md](../wildlife/rules.md) «A leister»)
  ← `actions_dive.gd` (what the hands do under the water: [body.md](../character/body.md) «Diving»)
  ← `actions_boat.gd` (a raft and a boat, decision 178, answer 4Б: an item with `vessel` in the hand, with the
  action button facing open water (`launch_spot`: the first half-cell spot ahead within `LAUNCH_REACH` past the
  hull's half length where the whole hull (the item's `hull`, `Vessels.hull_of`, pointing the way the player faces) is on water of one level, found just under the surface so the sea's water, flush with its cell's top, counts too, the surface no farther than `LAUNCH_DROP` from the feet) is put on
  the water — leaves the bag and floats (`Vessels`), the character sits in it and rows (`Character.riding`,
  `vessel`, `seat` 0; `front_kind` «launch»); facing a vessel with a free seat (the item's `seats`,
  `Vessels.seats`) — «board»: the first rows, the others ride (seat 1, `seat_at` — behind the rower); a launch,
  a boarding and a step ashore take the item's `vessel.board_swing` seconds; `step_boats` — a step of the session: the vessel
  follows the rower, pointing the way they row it (`Body.heading`; in one's own world, where the server takes the body told unchecked,
  the client tells it each frame, `LocalHost.steer`); once per `BOATS_EVERY` the seats are put in order (the rower left — the second starts
  rowing, no vessel — into the water), and from frozen water — to the nearest shore within `ASHORE_ROUND`;
  facing the shore (`ashore_spot`: ground `ASHORE_PAST` beyond the hull's edge that way, `Body.hull_reach`) — «ashore», the vessel stays at the shore;
  a vessel is near (`Vessels.near`: boarding, a launch beside another) by the distance to its hull's edge; a tap on a vessel with a
  free seat sits in it (decision 293; `board_vessel`, the request `vessel_board`: its hull within `TAKE_REACH` and no more than
  2 units over or under the feet, `in_step`; a far one is walked up to first, `far_tap.gd`), its cargo is among the storages near
  in the bag and in the vessel's menu; that menu (a finger held, [../ui/hud.md](../ui/hud.md)) and the bag's window take an empty
  vessel from there back into the bag (`take_vessel`, the request `vessel_take`); death leaves the vessel
  on the water; the vessels of the save are told one by one as they are put back (`Vessels.from_list` emits
  `changed`: in single player the client's link took the whole list before the save was read, and the moored
  vessels were not drawn after a restart, `save_test`); the button «Launch» in the bag window (the request `vessel_launch`, `launch_from_bag`) looks
  for water facing, then in eight directions (`launch_near`; the client greys the button out by its own copy
  when there is no water, and looks again every `LAUNCH_LOOK_MSEC` while the window is open, so it lights up
  as the player walks up to the water); every change of seat (sat down, got out, moved) at once sends the client
  `state_changed` (`_told`), otherwise the client for a moment still drew the character in the vessel on the
  shore; on screen one sitting in a vessel is the frame `sit`, a rower on the move — `row` (`player.gd`; as
  high as one stands, the hands on the oars: [figure.md](../character/figure.md)), the
  boat's oars (`oars` 2 of the item: they come with the boat, no item of their own) swing in time in
  `boats.gd` (`stroke`, `ROW_PERIOD`; each vessel's `phase` runs as fast as the vessel really goes against its item's
  `vessel` pace, `stroke_pace` between `STROKE_LEAST` and `STROKE_MOST`, as the walk follows `Player.gait`; the rower's
  frames read the same phase, `Player.row_phase`), at each stroke rings and a few drops at the blades (`WaterEffects.splash` `DROPS`) and a plash (`_dip`); a raft
  (`oars` 1) is paddled with one short oar drawn in the figure's frames (`paddle`, a stroke on each side by
  turns, `Boats.paddle_stroke`, splashes at the side `_dip_paddle`), from the bow of a moving vessel
  waves spread in a wedge along the way it went (`Boats._trail`, `WaterEffects.boat_wakes`, `water.gdshader`
  `boat_waves`); the jump button afloat (`Character.jump_off` on the client, the request
  `vessel_jump`, `jump_off`, answer 3 of the backlog) leaps off onto the shore near (`jump_spot`: ahead as
  `ashore_spot`, else dry ground or the shallows within `JUMP_SHORE` columns round the hull, `_wade_at`) or into open water
  `JUMP_OUT` cells past the hull's edge, the vessel left moored; the client draws the move as a leap (`Player.leap_from`);
  currents, answer 5А: `_feel_flow` in `step_boats` gives a body in water or on a vessel the river's current
  there (the water looked up where the player is, `Body.depth_at`: the host's own body is never stepped on the server; `Character.flow`, `Body.flow`, `currents` — the session's `Currents`; to the client by the event
  `flow`); `step_drift` once per `DRIFT_EVERY`, within `DRIFT_CHUNKS` chunks of the players, sinks what lies over
  open water to the bottom (left on the ice before the thaw; a death's sack goes ashore, `sacks.gd`) and carries piles on a river's bed
  while the water ahead is of the same level, ice holds; cargo, backlog 2к item 3: a vessel of `cargo` slots (raft 2,
  boat 6) holds an `Inventory` in its record (`Vessels._hold`, saved with it in `to_list` when laden, told to every
  client as `vessel_cargo` by `Vessels.loaded`, spoiling as in the open by `Vessels.spoil`, a step of the session);
  the bag requests name it by its id as a String (`ActionsBoat.cargo`: alive, sitting in it or within the hand's
  reach of its hull, `Vessels.far_to`, and the right «chests» where it floats); `take_vessel` takes a laden one
  into the bag as a chest with things (its stack's contents; a cargo takes a laden chest, but no laden vessel nor what holds one, `Inventory.hulls`; `Inventory.room_of` counts `cargo`, so it opens in the
  bag like a chest in the bag) and `_launch` gives them back to it; what it carries slows it
  (`Character.cargo_slow`: the item's `cargo.slow` at `cargo.full` kg, `cargo_kg` kept by `step_boats` and by Main
  from the client's copy); on the client `Boats` keeps a chest-like entry (`store`, `stores_near`), the bag window lists
  it among the chests near under the icon `boat`, a tap on a vessel with cargo slots opens it (`HudMenus.open_store`; the head's «take»
  button takes it up), and a sack lies at its bow while it carries anything (`Boats._show_cargo`, `CARGO_AHEAD`); everything
  on a vessel is culled by boxes fitted to the view, again only when it turned, rose, its oars swung or the view turned (`Boats._fit`))
  ← `world_actions.gd` (the action button `act_in_front` / `front_kind` / `front_choice`, `on_season`; a beast's
  body lying before the feet is taken, «take», «Pick up», after an animal to strike and before a shot; a touch
  or click on a cell — `dig_at` in the same order as the button, only at the cell and not in front of the
  body (2026-11-11): a shot, the rod, drinking; an animal on the cell (`_tap_animal`: `tend` / `strike` with
  the direction to the cell); a bed (`farm_at`); with hands and a sword — `tap_choice`: food, including from a
  bush, tree or grass next to the cell (`TAP_RING`), otherwise the most valuable on the cell itself (seeds,
  then the rest); grass with plants on it (flowers, herbs, nettles, mushrooms) ranks half a step above bare
  grass (`_mow_rank`), so plants are picked before the fibre of the ground, by a tap and by the action button;
  a cell's rank is kept `RANK_KEPT_MS` (2 s) while its material, the cell over it, its turf and the season stay
  (the action button looks over ~70 cells ahead at each step: 3.6 ms on a PC, ~30 ms in a phone's browser, now
  ~0.6 ms; the per-item ranks of `_rank` are kept for the loaded items, and `can_mow` drops air and covered cells first);
  a tree or a bush right before the face (the column the body stands against), else the bush the body
  stands in (bushes are walked through; `front_targets` lists it last), goes before all of that for the
  action button, whatever grows round it (`_faced`, 2026-12-04 trees, 2026-12-05 bushes);
  where snow lies `SNOW_GATHER` deep (`Clock.snow`, `WorldCells.peak_snow`) or the ground is snow, bare hands
  gather a handful of it instead of the fibre (`snow_gathered`: the item of the material with the role `snow`,
  open sky, nothing standing there; the grass stays, the snow is not used up); hail lying as deep (`Clock.hail_lies`) is
  gathered as snow too, but not off a cell with a flower or a crop (`_hail_gathered`);
  then the cell itself — a tree, grass, dig. A click with hands or a sword on a bush
  (`gathering.target_at`) goes the same way: `controls.tap` sends `DIG` to the bush's cell). A new rule of
  the hands goes into the part of its topic; if it calls a later part — into that part or lower down the
  chain.
- `src/shared/game/placed/vessels.gd` — rafts and boats on water (decision 178, 4Б): a record `{id, item, at, turn, by}` (`by`:
  who rowed it last, `take_oars`; `NOBODY` in a world saved before: whose map shows it from afar,
  [server.md](../network/server.md) «The far land»),
  `launch`, `move` (the signal `changed` when it moved by `TELL_MOVE` or turned by `TELL_TURN`), `remove`
  (`gone`), `near`, `record` for the client, `to_list` / `from_list` — in the world's save (`vessels` in the
  meta); who sits where is with the characters. On the client `src/client/view/models/boats.gd`: the item's model on
  the water (on the world's pixel grid, its shadows on itself by `hull_shade.gd`, see
  [shadows-shaders.md](../rendering/shadows-shaders.md)), one's own vessel under one's own body; a touch of an empty one — `gathering.gd` («Pick up into
  the bag»).
- `src/shared/game/hands/crews.gd` — work in a group (decision 210, queue 2в item 9; Session's `crews`): a long work of
  one player (felling a tree, digging, building by the blueprint, a job at a station) may be joined by those
  within `REACH` (4) cells of its point. The rules mark such a swing with `crew` (`crewed`: `chop`, `dig_at` and
  the action button's digging, `Plans.build`), `Requests._crewed` tells it to `Crews.worked` and the swing comes
  back `PACE` times shorter (×2.2 for two, ×3.3 three, ×4.4 four, ×5.5 five, the most: each at it works 1.1
  times as fast as alone, so joining beats felling side by side, the user's ask 2026-12-16); a tree down ends the
  group (`finish`). A station's job (`step`: the first job worked on at a station, its middle as the point)
  goes that much faster through `Character.crew_pace` (`Workshop._haste`, the client's copy too). Each helper
  needs an axe to fell, a shovel or a pickaxe to dig (nothing to build or at a station; else the hint
  `[you_need_the_tool_of_this_work]`), pays its stamina and the tool's wear at each of the lead's swings and
  learns the work's skill (at a station: the craft by the second; at a build: the points the lead's block taught, the
  swing's `taught`); `helped` → `Protocol.CREW_SWING` swings its
  figure along (`reach` at a station); the others see a helper's moves with the flag `Protocol.HELPING`, so its
  axe's blows shake the tree but leave the way it falls on screen to the lead's (`TreeHits.hit` `leads`), as the
  server fells it away from the lead and drops its logs that way. The help ends by the same button (`join` again, `Protocol.CREW_JOIN`, in
  `SPARING`), by any work of the helper's own (a request of `PACED`), when the lead stops for `LINGER`
  seconds, the helper goes out of reach, puts the tool away or tires. `PlayerLink` tells each player what they
  may join and do (`Protocol.CREW`, `joinable`); on the client `src/client/game/crew.gd` keeps it and
  the action button joins or leaves (`Crew.offered`: helping, or a work near and its tool in the hand, not in
  the build or farming mode; then it is lilac, `UiStyle.ACTION_LOOKS[3]`, with the icon `crew` and the work's word,
  pressed down while helping; a press, not a hold, `Controls`; the user's pick 2026-12-16, as music's «Вступить»). Tests:
  `session_test.gd` (`_test_crews`), `security_test.gd` (`_test_requests_crew`); the look: shots `crew`,
  `crew-helping` (`tools/shot/shot_hands.gd` `_crew`).
- **A shield** (backlog 2ав.3, `src/client/input/work/shield.gd`, `Shield`; the rules: [respawn-pvp.md](../territory/respawn-pvp.md)):
  taken out of the bag or the hotbar it goes into the hand beside the weapon's, which stays in use (`Controls.put_in_hand`),
  and an upright phone shows both hands then (`Hud.one_hand`). On a touch screen the button «Shield» stands beside «Jump», on the
  stick's side and of its size (over it where big controls leave no room; the bar keeps clear of it while a shield is in hand), while
  an enemy is near (`Shield.enemy`: a beast that attacks within `BEAST_NEAR`, the other of a duel, in a fight any player who
  may be hit, else one who draws a weapon, within `FOE_NEAR`; it stays `STAYS` seconds after) and holds the shield up while
  held; with a mouse, the button of the hand that has the shield. Up, the body turns to the enemy by itself, the hands do
  nothing else, and one the server let down (`BLOCKED`) is raised by a new press only.
- **The dash** (backlog 2ав.2, `src/client/input/work/dash.gd`, `Dash`): the stick pushed twice, or the button of the dash over the jump's with an
  enemy near; the rules and the setting: [strikes.md](../wildlife/strikes.md).
- **Drawing a weapon and a blow held on** (the user's asks 2026-12-21): `src/client/input/work/weapon_aim.gd` (`WeaponAim`,
  owned by `Controls`). A weapon that shoots (`Tools.shoots`: a bow, a sling, a spear, a snowball) is drawn while the action
  button, its key or the press on the world is held (`begin`, `Protocol.DRAW` true) and shoots as it lifts
  (`release`, `Protocol.SHOOT` with the point aimed at); the server times the draw by the item's `draw` seconds
  (`ActionsFight.draw`, `draw_share`, not saved: `Character.draw_from`). A press locks on the beast or the other
  player the way the player looks (`lock_ahead`, `LOCK_CONE`), the one under the finger, or the point pressed; the
  one locked is outlined (`AimMarks.outline`, `SpriteOutline`: a twin of its sprite). While drawn the
  wedge the shot flies within lies on the ground (`AimMarks.show_wedge`, `aim_wedge.gdshader`: as long as
  `shot_reach`, as wide as `spread`, red → yellow → pale blue as it narrows, a wide shade outside its edges),
  eight notches tick with a rising pitch and buzz (`draw_tick`, `Vibration` "notch", "drawn"), and the figure holds
  its work's pose (`Player.draw_pose`, others by the `DRAWING` flag). A sword or a knife pressed at someone within
  `MELEE_LOCK` locks on them (`melee`) and, held on, gathers the blow (`begin_blow`): an arc drawn over the beast
  (`AimMarks.show_arc`, `aim_blow.gdshader`) filled across as a dial, a rising gust (`blow_charge`, stopped as it is
  struck, `Sound.stop`), the blade raised; let go, it is struck (`Controls.blow_now`), up to `STRONG_BLOW` times as
  hard (`ActionsFight.drawn_blow`). A working tool (`Tools.fights`) locks so within `TOOL_LOCK` only on a beast that
  attacks or, in a fight, on a player, and strikes at once, again and again while held; the auto tool leaves it in the
  hand meanwhile. A sword (`Tools.strong`: its `strong_area`, `strong_chop`) charges so at no one too
  (`WeaponAim.strong`, the user's ask 2026-12-22): let go at least `STRONG_FROM` (0.5) of its draw, its blow
  (`WorldActions.strong_blow`, before the body taken and the rest of the action button's work) chops the tree right
  before the body with `strong_chop` (0.4) of the blow grown by the hold (`ActionsGather.chop`'s `power`; far less than
  an axe, and slower for the hold), else cuts the tall grass of an arc `strong_area` (3) cells wide (`mow_swing`'s
  `area`; a scythe's cuts the grass to the ground), knocking the berries off the ripe bushes in it; the auto tool takes
  no axe for it (`Controls.act_in_front`, `WeaponAim.last_share`). Held a moment it works as a press. On a touch screen
  the stick aims a draw by the action button (`WeaponAim.stick_way`, `look_way`, `_follow_stick`: past `STICK_AIM`;
  the lock stays while the one locked is within `LOCK_CONE` of the stick, else the one it points at is locked), and
  the arc of a blow at no one turns with it. Walking widens the wedge (`ActionsFight.WALK_SPREAD` × the share of the
  pace, `Character.pace`, the server's), and walking over rough ground it sways by itself (`WeaponAim._step_sway`:
  `SWAY_MOST` × the pace × how far the ground round the feet rises and falls, `ROUGH_FULL`; the point sent is turned
  with it, `aim_point`). Tests: `actions_test.gd` (`_test_strong_blow`). The shot's sounds: the loose (`bow_loose`, else `swish`), `shot_fly`, and
  `shot_hit` with the "shot" buzz as it meets, else `shot_land` where it falls (`Controls._shot_sounds`). Tests:
  `skills_test.gd` (`_test_aim`), `security_test.gd` (`_test_requests_draw`); the look: shots `aim-loose`,
  `aim-half`, `aim-drawn`, `aim-skilled`, `aim-melee`, `aim-draw-gif`, `aim-near`, `aim-far`, `aim-range-*`,
  `aim-blow-gif` (`aim`, `aim_grow`).
