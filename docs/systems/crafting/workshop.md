# Workshop, knowledge, quality, queue

Part of [Crafting, stations and things on cells](../crafting.md). One character's crafting, recipes known, quality, the queue, the registry of recipes.

- `src/shared/game/craft/workshop.gd` — one character's crafting (`game.workshop`): `stations()`, `recipes()`,
  `why_not(r)` (also out of season: a recipe's `seasons`, `Crafting.in_season` with `season()` of the
  character's clock; a snowman only in winter), `redye(i, dye)` (a thing of the bag dyed anew or washed at a dye vat near, see character.md), `placed_to_redye()`, `redye_placed(e, dye)` (furniture set down near a vat, dyed where it stands), `start(r, times, dye)` (a dye picked in the «Краситель» row, not shown with no dye in the bag (only «own colours»), at a vat always: `dye_why_not` — in the bag, a
  dye, the thing has `cloth`; one portion goes with each job's materials, `CraftQueue` job `dye`, and what is
  made is dyed, `Inventory.dye_of`), `cancel`, `update(delta)` (the finished and the by-product by `_receive`,
  the wear of the recipe's tools by `wear`), `waits_for(r)` (what the work waits for: a station, a tool, a
  thing in the bag), `use_tool`, `repair` (at a station with `repairs`; away from one, `whetstone.gd` below),
  `give_free(r)` (the test «Free items», `Rules.free_items`: the
  recipe's product into the bag without materials, the request `craft_free`; the crafting tab then shows all
  recipes and the button «Get» in the recipe's top right corner), `give_all()` (the switch turned on: one of
  every thing of the game into the bag, made wider for them by rows of 8 through `Inventory.grow`, the request
  `give_all [true]`) and `take_back_all()` (turned off: the bag back to its own slots, `give_all [false]`),
  `time_of(r)` and `blow_of(r)` (a job at a lit station near with bellows beside it, the item's `blows`, goes
  `bellows.pace` times faster: `Placed.blow_pace`, `Placed.blower_of` within `BLOW_REACH`); the signals `changed`, `made`.
- Where what is made goes (`Workshop._receive`, decision 236, backlog 2у item 2; the materials a cancel gives back
  too): into the bag; what does not fit into the ordinary chests near that the crafter may open
  (`Placed.stores_near` with `plain`, within `CHEST_REACH`): first the nearest where such a thing lies, then the
  nearest with room, told «Laid in: Cord ×1 → Chest» (`[put_into_s]`); only with no room there at the feet, «The bag
  is full». A thing made into a chest counts as had (`Knowledge.had`), so its recipes open though it never lay in the
  bag. At a death nothing goes into the chests (`_on_dying`). What is gathered, felled or hunted still falls at the feet.
- Stations that work by themselves (item field `alone` with `storage`: the kiln, the forge, the bloomery, the drying
  rack, the smokehouse, the compost bin, the campfire and the fireplace; decisions of 2026-12-19, «пассивные станки», 273
  and 279): `Workshop.start` of a
  recipe made at one (`works_alone`) calls `leave` instead of queueing: its materials are laid into the slots of the
  station near with the most free ones, one at work first (`alone_station`), and turn there into what it makes. How it
  is laid in, how long it takes, when the points come and what the window shows: [station-loads.md](station-loads.md).
  `why_not` says «Нет места» when the station has no slot for it; a cold station takes work in and waits for its fire.
  The craft tab has «×N» in the place of «×5» there: N is a full stack (less when there is less to make it of; no word
  on the button, the user's pick of 2026-12-22, its hours stand under the same «×N»); «Повторить последнее» fills one
  more slot after a full one. Under the recipe stands a line for each station near its work goes into
  (`src/client/ui/bag/station_work.gd`, `StationWork`): the slots with a strip under each of how far it is, the game hours
  till the next is ready, those its fire burns on (`Placed.burns_on`; red when it goes out before the work is done,
  «погас» when out) and a button that takes what is ready (`bag_all`). Jobs of these recipes queued in an older save
  still finish in the queue, standing by the station.
- Recipes that lay a thing into a store (decision 230, backlog 2с item 2, «положить в станок»): made from the data
  by `Crafting.put_ins` (no file holds them), one for each thing that ferments (`ferments.to`) at a store that
  `brews` and takes it (`Items.ferments_at`: the fermenting barrel, for a young cheese the cheese press), for a fish trap's `fish_trap.bait`, a crayfish trap's `night_catch.bait`, a hive's
  `hive.bees` and the bait of the animals a trap catches (their `trap_bait`, else `tame_food`, as
  `ActionsTame.trap_takes` picks them), named `<mod>:put_<item>` (`_in_<store>` for a second store), with `puts`
  true. One at a store that brews is called and drawn as what the thing turns into (`shows`, `Crafting.shows`: «Сидр»
  for juice, the user's pick of 2026-12-21), any other «<thing> → <store>» (`[put_s_into_s]`). They live in `Crafting.PUTS` and `BY_ID`, not in
  `RECIPES`: they make nothing new, so the content graph, the reports, the knowledge book and progress_test leave
  them out; `Crafting.ALL` (RECIPES + PUTS) is what `Knowledge` learns and the craft tab lists (on «Все» and the
  store's own tab, not on the kind of the thing; `CraftPlan` never uses one as a part). Such a store is a station
  near (`Crafting.put_store`, `Placed.stations_near`, `alone_station`); `works_alone` is true for these recipes,
  and `Workshop.leave` calls `put_in`: the thing goes from the bag and the chests near (not that store) into the
  store at once as it was taken (its age, its quality), with no skill points or wear; there it goes on by the
  store's own rule (what ferments ferments, `Inventory.ferment`; a bait lures). The craft tab shows «0» for its time, at a store
  that brews the game days it takes to turn. A tap on such a store opens its slots while
  anything is in them, else its recipes; the strip of a station that works by itself or such a store in the bag
  has a hammer button at its end that opens its recipes (`InventoryWindow._chest_line`).
- `src/shared/game/placed/stock.gd` — what a character crafts from (`Workshop.stock()`), builds the blueprint's blocks
  from (`Plans.stock_of`) and lights and feeds a fire from (`Placed.light`, `feed`), all three by `Stock.of(who, placed)`:
  the bag and the chests near it
  may open (`Placed.chests_near`: within `Stock.REACH` = `Workshop.CHEST_REACH`, 5 units, as far as a chest opens, and in a claim only
  with its «chests» right; everything that stores, a rack or the travellers' box too), nearest first, counted as one bag (`count`) and spent from the bag first, then the
  chests (`remove`); tools only from the bag (`slots`). The
  workshop's `why_not`, `start`, `dye_why_not` and `waits_for` (what a job keeps) and the craft tab
  (`CraftPanel`: the grid, the materials' counts, the dyes, refreshed when the chests near change,
  `_stock_key`) read it.
- `src/shared/game/player/knowledge.gd` — a recipe is known when all its materials have been in the bag (`look_at`; `had`: made
  into a chest; `knows`) and the skill of its work has reached its `level` (decision 202: `Crafting.level_reached`, the best
  level ever, `SkillSet.best_level_of`; a skill's new level calls `learn`, told «Ремесло, уровень 2: новые
  рецепты …»); the signal `learned`. The known recipes are saved (`known`), so a faded skill keeps them; a save
  without `known` keeps all its things opened. `from_dict` fills it from a save and looks for recipes the things open;
  `take` is for the client's copy: it takes only the parts told and the recipes as told, since going over all recipes was a
  hitch of 3-5 ms a second on a walk past new plants. `locked()` — those a level short, for the book; `locked(stations)` — of
  them those made at one of these, for the craft tab opened at a station where none is known yet. `Workshop.why_not`
  refuses one a level short (`[needs_skill]`). `almost()` — the recipes nearly known for the knowledge book (decisions
  200, 274): recipe id → the things never had, of a recipe with two things or more to use up, at least half of them had; each
  missing one is given by the world (`ContentWays.given`: fibre comes off the grass, though weeds are made into it too), made by
  no recipe or made by a known one, so the book looks at most a step ahead (no iron sickle before the bloomery). A recipe that needs a tool of a class that no item in the world has (a world
  without part of the bundles) is not learned and not shown (`Crafting.possible`).
- `src/shared/game/player/nearest_steps.gd` (`NearestSteps`, decision 237) — the nearest steps the knowledge book tells
  ([ui/hud.md](../ui/hud.md)): up to `MOST` things never had that are one link short. The link is the making alone (the
  recipe known, its station and tools had), one material never had (as `almost()` tells it, and to be found now with the
  tools had or made by a recipe that is ready), or the skill's level, at most `LEVELS` short. A thing whose station or
  tool was never had is no step: that one is a step of its own. The order: how many things never had have the step in
  their shortest chain. The chains are walked over the ways things come about (`ContentWays`, with the hands' rule
  `can_do`), a making at a time, from what the character has had and what the world gives to its tools; levels on the way
  are not asked. So a kiln comes before a mug, and what nothing is made of is no step. A step that waits for another one
  told weighs a tenth (`WAITING`), so the three lead different ways. `prepare()` turns the ways into tables of numbers
  once for the set loaded (~30 ms on a PC; made ahead a part a frame as the game begins: `prepare_part`, `HudMenus._process`), a look at a character then takes
  ~6 ms.
- `src/shared/game/craft/quality.gd` — the quality of things (decision 181): a number 1–100 at a stack
  (`Inventory.quality`), up to 120 (`BEST`) for what a practised hand made (`mastery.gd` below), 50 — as before quality. What is got by hands (`by_hand_of`: gathering, chopping,
  digging, hunting, wool, fishing) — from the strength and quality of the tool in the hand and the work's
  skill (`gathered`, a spread of ±5), the place does not matter; what is made — the mean quality of the
  materials `needs` (`of_materials` by the `took` of the queue's work), no better than the skill's ceiling
  (`skill_cap`: 50 without a skill, the skill's `quality` on top), of the best station near that does the
  recipe (`Workshop.quality_cap`, the item's field `quality_cap`: a campfire 70, a fireplace 90), and of the
  recipe (`quality_cap`: a wooden pickaxe and scythe — 30). What it gives: durability (`durability`,
  `Inventory.wear_tool`) and the warmth of clothes, the satiety, healing and water of food — `lasts` (×1.7 at 120, ×1.5 at
  100, ×0.6 at 10), the tempo of a stroke — `faster` (`tool_record`: `Player.tool`, `Controls.tool_record`; it stops at 100, so a
  masterpiece lasts longer but strikes no faster: fights between players stay as they were). A
  crop stores the seed's quality as the fifth field of the bed, the harvest — near it (±8, `crop`), the
  Farming skill a little on top (`ActionsFarm.crop_quality`): better seeds give a better harvest. In the bag —
  a barely noticeable inner glow of the cell's background under the icon by grade: from the edges to the
  centre, smoothly fading, and the more noticeable the better the thing (`grade`: bad — reddish, plain —
  grey, ordinary — warm, good — greenish, excellent — golden, a masterpiece, past 100, — golden with rounded golden corners,
  `HotbarSlot._draw_corners`; `HotbarSlot.grade`, `GRADE_TINTS`, `ItemIcons.glow_of`
  for a stack: the hotbar, the bag, the chests, a trade) and the chip
  «Quality» in the description (`FactChips.item_groups`, where durability, satiety and warmth are too — with
  quality).
- `src/shared/game/craft/marks.gd` — maker's marks (backlog 2о item 5): a thing made by hand that is a tool or a weapon,
  clothes or a bag, an instrument or furniture (`Marks.marked`: `Items.category` in `KINDS`, nothing whose text says
  something else: signs, canvases, books, notes, trophies; nor what comes back new from its use, `PASSING`: a vessel for
  water, a boat, a rope) carries its maker's name (`Player.player_name`, made safe,
  24 letters). It is kept after the slot's own text (`Inventory.text_of`: a dye's id or nothing) past the control mark
  `MARK`, so it goes wherever a slot's text goes (a chest, the ground, a save, the craft panel's dye); what reads the
  dye reads `Marks.own` of it (`Inventory.dye_of`), the maker is `Inventory.maker_of`. Things of two makers do not
  join. After the name, past `HALLMARK`, stands the hallmark of the maker's hand, a digit 1–5 (`mastery.gd`); name and
  hallmark together are the signature, which moves as one (`Marks.signature`, `maker`) and is taken apart by who shows it (`name_in`,
  `hallmark_in`). Worn, the signature is `Inventory.gear_by` (saved as `gear_by`); set down, it is the thing's `mark` apart from its
  `text`, with its `quality` beside it when not a plain one (`Placed.put`, `record`, `more_of`; both given back by `take_up`).
  `Workshop.finish` and `StationLoads.fill` sign what is made; the materials a cancel gives back keep the dye and the maker they had
  (`CraftQueue` job `took`, `Inventory.took_text`). Shown: a chip with the maker beside «Quality» (`FactChips.item_groups`'
  `maker`), the hallmark's coin (`src/client/common/hallmarks.gd`) in the place of the hammer, the strip of a chest
  set down and the pointer's hint over a thing set down (`[thing_by_s]`), the name alone.
- `src/shared/game/craft/whetstone.gd` — the whetstone (backlog 2т item 3, decision 235, the user's picks of 2026-12-22;
  the bundle `content/tools/whetstone`): sharpens a worn tool of the bag anywhere, with no workbench near. The stone is
  a thing whose field `sharpens` names the classes of tools it takes (`takes`; none that is `brittle`: glass), looked
  for in the bag (`stone_for`). A sharpening gives back every stroke worn off and grinds a share of them off the tool
  for good (`cost`: the stone's `sharpen_loss`, 0.2), so a tool gives as many strokes in all sharpened early or late,
  about five times its own; one worn by less than a tenth of what it has is refused as `keen` («still keen»), and
  sharpening costs the stone one of its own `durability`. A workbench mends the wear and what is ground off alike
  (`Workshop.repair` → `Inventory.mend`), for the tool's `repair`, a tool ground down and not worn too
  (`why_not_repair`). `worst(inv, stone)` is the tool nearest to breaking of those that need it: what the stone itself
  is used on, held (`Controls._sharpen`) or chosen in the bag. The request is `sharpen` [the cell].
  What is ground off lies in the slot's text after the maker's name and hallmark, past the control mark `GROUND`
  (`Marks.ground`, `Marks.join`'s last argument), so it goes wherever the name goes and needs no field of its own in
  a save or on the net; `Marks.own` and `Marks.maker` leave it out. Whoever builds a slot anew passes `text_of(s)` on,
  or the tool comes out whole and unsigned.
- `src/shared/game/craft/mastery.gd` — mastery of a kind of thing (backlog 2х item 9): the more things of a kind a character has made,
  the better the next ones come out. Only what carries its maker's name counts, in five kinds (`kind_of`): tools that wear,
  weapons, clothes with bags, ornaments (worn on the neck, the wrists or as an ornament; what warms there, a scarf, is clothes), furniture with musical instruments. Each is a record
  of `skills` (group `hand`, `content/core/data/skills.yaml`; [character/skills.md](../character/skills.md)) of five levels,
  each a hallmark: copper, bronze, iron, steel, gold. A thing made gives a point and `PER_LEVEL` (0.25) more for each level of
  its recipe, by the share the same recipe made again leaves (`SkillSet.gain_recipe`): `Workshop.learn`, where the work's skill
  gets its points, while the character is out of the world too (`AwayWork`) and when what was laid into a station is done
  (`StationLoads.reward`). A new thing comes out better by 4 a hallmark, 20 at the last (`bonus`), on top of what its materials, the
  skill and the station gave (`Quality.mastered`): past 100, up to `Quality.BEST`; never past the recipe's own `quality_cap`,
  and what no hand masters (materials, food) stays within 100. The craft tab's chip «+N» with the coin says how much
  better the thing chosen will be.
- `src/shared/game/craft/craft_queue.gd` — the queue: goes while the station is near and the crafter lives (a death
  cancels it into the bag, so into the sack, what does not fit beside it, never into a chest:
  `Character.dying` → `Workshop._on_dying`), and while the crafter is out of the world (`AwayWork`, below); pause
  (saved, `Workshop.to_dict`) and cancel with a
  return; each work has its number (`serial`, saved), by it the by-products are decided. A job queued after its parts
  (`add(r, inv, dye, later)`) may wait for its materials (`wait`, saved): `claim(inv)` takes them when it comes
  first, before it is worked on (`Workshop.update`; spent meanwhile, it is cancelled with «Не хватило материалов
  на …»). Its rows (`groups`: jobs of one recipe and dye side by side) are at most `MAX_JOBS` (20), its jobs at most
  `MAX_RUNS` (200) in all (`has_room`, `room`; the user's pick, 2026-12-20): a house's planks are one row. The craft
  tab shows a cell a job when they fit, else a cell a row with how many it makes «×N» (`CraftPanel._rows`); the cross
  on such a cell cancels the whole row (request `craft_cancel` [i, true], `Workshop.cancel_row`). «MAX» asks for
  `MAX_RUNS`. A plan's chain is ordered by depth (`CraftPlan.grouped`): all the parts, then what uses them.
- `src/shared/game/player/away_work.gd` — the queue of a character out of the world goes on while the world runs (backlog 2ю
  item 7, the user's pick 2026-12-22, decision 245). Nothing works on it meanwhile: it is made up for on the return.
  With the jobs `crafting` keeps `up_to`, the second they were last worked on by the seconds of play the world has run
  (`Clock.ran`: [session.md](../session.md)); `Workshop.settle`, called once a character's record is read, finds the
  world further on by `LEAST` (2 s) or more and makes an `AwayWork`, and `Workshop.update` steps it till the queue has
  caught up: `STEP_US` (2 ms) a tick at most, once the land under the feet is made. Its rules are those of a queue beside its
  crafter: what is made by hand goes on all along; what is made at a station, as long as one stands near the place come
  back to that they may use; at a fire, only while it burned last (`Placed.burned`), with bellows faster; the first job
  that cannot be worked on stops the rest. What is made goes the same way (`Workshop.finish`: the bag, a chest near, the
  feet; the skill grows, the tools wear, `Workshop.made` tells the collectible cards of it), but is told in one line, «Made
  while you were away: …» (`line_of`), with no sound of each (`Workshop.catching_up`), and the line waits for the loading
  screen to go (`LateNotices`). A job queued since the return (`CraftQueue.serial`) gets none of
  that time. A single player's world does not run while the game is closed, so nothing is made up for there. Not to be
  changed: in the world, a crafter who walks away from the station still makes the queue wait. What was laid into a
  station that works by itself needs none of this: it goes on there with nobody near ([station-loads.md](station-loads.md)).
- `Workshop.queued_count(id)` — how many of an item the queue makes; `Workshop.lacking_jobs(short)` — for the build
  mode's auto build with «Создавать недостающие блоки» on (backlog 2з item 5): for each item short, the first recipe known that makes it and
  can start now, by itself or with its parts, [recipe id, times] each, the most short first; left out while a part of
  it is on its way in a station (`parts_coming`). `Workshop.getting_ready()` counts what the stations near have under
  way: the auto build waits for it.
- `src/shared/game/craft/craft_plan.gd` — making a thing together with its parts (decision 217, the player's switch
  «Делать вместе с заготовками» in «Настройки → Игра → Изготовление», `craft_parts`, off by default): `plan(r,
  times, from, known, ok, room)` puts before recipe `r` the known recipes that make the materials it lacks (and
  theirs, `MAX_DEPTH` 4 steps deep, `BUDGET` recipes looked at a time), each only when it can be started but for
  its materials (`Workshop._ready_but_materials`: its station near, its tools, its season, its level) and only
  when what is there is enough for all of them; [] when it cannot be or needs no parts. What a recipe takes of a
  group (`any`: three of any wool) is counted too and has to be there, the plan makes none of it. By-products are not
  counted on. `Workshop.parts_plan(r, times)` plans it for the character; `start(r, times, dye, parts)` queues
  it (the parts take their materials at once, `r` waits for them: `CraftQueue` `wait`); the request `craft`
  [id, n, dye or "", mode]. `start(…, PARTS_ONLY)` queues only the parts (the request's last field: `PARTS_NONE` 0,
  `PARTS_WITH` 1, `PARTS_ONLY` 2). A part made in a station that works by itself is laid into it, and what is made of
  it waits till it is ready, to be asked for again (`_start_chain`, [station-loads.md](station-loads.md)). The craft tab (`CraftPanel._show_details`) shows such a recipe's parts as the
  group «Заготовки» (`CraftPlan.parts_of`) beside its materials; with the switch on «Сделать» starts it with them,
  with it off the button is split (the user's pick, 2026-12-19): «>|» (a third, amber) queues only the parts at
  once and «Сделать» stays faded till they are made; «>|» fades while the queue holds a job making one of them or a
  station near has one under way (`Workshop.queued_any`).
- `src/shared/content/crafting.gd` — the registry of recipes: `get_recipe`, `missing` (what it spends and what
  it holds in the bag), `lacks_tool`, `why_not` («A tool is needed: …» by `Items.tool_title`), `take` (only
  `needs`), `outputs(r, n)` and `comes` (a by-product by chance from the work's number, with no random
  numbers), `canon` (old ids), `check` (each recipe's station is a station, wear only with a tool). Whether
  every recipe can be made from the start is decided by the content graph `content_graph.gd`
  ([content.md](../content.md)).
