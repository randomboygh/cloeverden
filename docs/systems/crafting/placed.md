# Things on cells

Part of [Crafting, stations and things on cells](../crafting.md). `placed.gd`, models of things, the crafting panel.

- The code is a chain of parts (each calls only itself and the parts before it; callers preload `placed.gd`):
  `placed_kinds.gd` (constants, signals, what a kind is: `is_fire`, `is_door`, `is_opening`…, the models'
  shapes, the saved record: `record`, `SAVED_NUMBERS`) ← `placed_store.gd` (the things and lights set down and the
  cells they block; `put(item, cell, more)` takes the rest by the record's own field names, and `more_of` turns a
  saved record into that `more`, audit GAME-9; `set_day` is the game day it was set down on, today's where `more` does not
  say, −1 for none known (an old save): what sets a thing down anew where it stands or moves it must hand it on, or it grows
  young again;
  the index, saving, the start's camp, free ground) ← `placed_spots.gd` (where a thing fits: `put_spot`,
  walls, ghosts of the blueprint, a light's cell) ← `placed_build.gd` (set down, take up, move, openings cut
  into walls) ← `placed_fires.gd` (fires and fuel, rain, rain catchers, melting, spoiling, `step`) ←
  `placed.gd` (doors, bells — `ring`: a touch where the land lets one open doors, not again within `BELL_GAP`, told by
  `rang` to the server, which tells the players within the item's `bell.reach` which `bell.sound` it is — signs, crosses, beds, seats).
- The index (`placed_store.gd`, GAME-2): what names a thing → it (`by_key`), the
  north-west cell → its things (`cornered`, `at`, `light_at`), the chunk of
  `INDEX_CHUNK` cells → its things (`near(lo, hi)`: those whose square may cover the columns, by `widest`), and
  the lists `fires`, `beds`, `seated`, `stores`, `catchers`, `snows`, `traps` (in the order of `things`), of the lights those
  that keep beasts off and that warm (`scarers`, `heaters`), and
  for fires, beds, seats and traps their own chunks (`_role_chunks`, `near_role`, `role_round`: the per-frame
  looks round a body go over the few near it, audit GAME-103); kept by `put`, `put_light` and `_forget`, built
  anew in `read_footprints`. The rules asked every tick (`burning`, `seat_near`, `bed_under`, `nearest_bed`,
  `stations_near`, `_shut_door_on`, `_in_open_door`, `Warmth.fire_heat`, the traps' step, `Decay._wear_things`,
  `Character.find_respawns`) look only at those, not over every thing of the world; `things` keeps its order. The character asks `seat_near`, `burning` (and the hot ground and pricking plants) only when its body enters another cell, after a bump (`Body.bumped`) or every `SPOT_EVERY` (0.1 s), not each frame. A thing is never moved in place (a move is a remove and a
  `put`), so the index needs no other hook; `tests/unit/hands/placed_index_test.gd` compares it with a look over all.
- What names a thing is its `key` (`key_at`): the first cell it fills, shut. Not its `cell`: a thing wider than deep stands
  on the far side of its square in two of its turns, so a mat by a double door, or two benches back to back, share a
  north-west `cell`, while no two things fill one cell. Requests, events, windows and the client's nodes go by `key`
  (`by_key`; `key_of` for a store that may be a boat's or a bag's); `cell` says where the thing is drawn and begins. `at` takes a
  `key` first, then a north-west cell: for the rules that only ask what is there. A ghost thing has a `key` too.
- `src/shared/game/placed/placed.gd` — things on cells by the item's class `prop` and its flags (below):
  `put_from_bag`, `take_up`, `put_out`, `light`, `feed`, `destroy`, `stations_near` (with `who`: only the
  stations whose claim gives it «chests»), `stores_near` (the things that store within a reach, nearest first, with
  `who` only those it may open, with `plain` only the ordinary chests: `Items.is_chest`, a chest, a cupboard, a barrel, a
  safe, but no rack, furnace, compost bin, fermenting barrel, hive, trap or box for travellers, whose item has a field of
  `Items.MORE_THAN_CHEST`; a new field that makes a store more than a chest goes into that list) and `chests_near` (what
  they hold, all of them): crafting, building and fires take from everything that stores (`Stock.of`), but where the
  player did not name the store things go only into an ordinary chest (`Requests._plain_chests`, `Workshop._receive`;
  decision 236); `burns`; a campfire burns
  on fuel: a record's `fuel` is the seconds of burning (no more than the item's `fire.most`, a new one is
  placed with `fire.start`, 0 — burns for ever), `feed` and `light` put one fuel from the bag, or when it has none from
  the chests near (`_take_fuel`, `Stock.of`, decision 236; `fuel_for`: the
  shortest — a twig before a log; the seconds — the fuel's `fuel_time`; a fire with `fire.hot` — the forge, the
  bloomery — burns only `hot` fuel, charcoal, `Items.feeds`, any while no loaded item is hot); a light set down burns
  `burnt` up to its `burns` and is gone, a lantern or an oil lamp (`burns_to`) stands empty in its place and `refuel_light` fills it
  there, hanging as it hung, with one `lamp_oil` (tar, fat) from the bag, or with its `refill_with` (a candle into an empty pumpkin lantern); a light
  that `floats` (a floating lantern) is set down only on the top cell of open water (`stands_light`, `light_spot`) and goes
  out when that water freezes or is gone (drawn bobbing and drifting apart before a boat like the water lilies, `GardenDecor._bob`); `step(delta, rain)` in the session's
  step burns it and puts out a burnt-down one (the signal `burnt_down`: the session's `WorldActions.leave_ashes` drops the fire item's `ashes` on the cell south of it, ash for the grey dye; a fire put out by rain or a hand leaves none), and under the open sky (`WorldData.roof_level`) — after
  `RAIN_OUT` seconds of a downpour or storm (`RAIN_HEAVY`, the count `wet`); an extinguished one keeps the
  remainder. A fire keeps when it was last lit and when it went out (`lit_at`, `out_at`, by `Clock.ran`; `burned(e)` gives
  both), so the queue of a crafter out of the world knows how long it served (`AwayWork`, [workshop.md](workshop.md);
  `stations_of` finds the stations near with their fires cold or burning). Only the save holds the two (`saved(e)`, the
  record and `FIRE_TIMES`): a client is not told them, a fire moved in the build mode keeps them, one moved to another world begins anew. A campfire in the open in a wind (`step(delta, rain, wind)`, `Clock.storm_wind` from `Body.WIND_FELT`,
  fully at `Body.WIND_FULL`) burns up to `WIND_BURN` faster and a downpour wets it up to `WIND_WET` faster (a hearth
  keeps the wind off); a forge or a bloomery with bellows beside it (`blower_of`: an item whose `blows` names
  it, within `BLOW_REACH`) burns its fuel at the bellows' `bellows.fuel` of the pace; the client leans its flames, sparks and smoke downwind and brightens it
  (`Effects.fan_fires`, `FAN_LEAN`, `FAN_BRIGHT`). The copies learn the remainder by the signal `fuel_changed` (the request `prop_fire` with `true`
  lights or adds, the event `prop_fuel` once per `FUEL_TELL` seconds of burning). A tap on a campfire opens
  its slots, where food cooks by itself ([station-loads.md](station-loads.md), «A campfire and a fireplace»); how much is left is seen by the fire itself: `Effects.fire_strength` by `fuel_share` (by the
  root of the share: one just lit is already lively) — a full one burns wide, high and very bright, with
  sparks and far light, one burning down — low dim tongues and short light (`Props` by `fuel_changed`); the
  «Craft» tab at a campfire — the button «Add fuel» beside «Put out»/«Light», with a strip of the reserve
  below (`CraftPanel._draw_fuel`; unavailable at a burnt-out one, a full one or with no fuel in the bag or the chests near, in
  the hint — how much longer to burn). A hearth of a stone that takes the heat in (`fire.keeps_heat`: the soapstone stove)
  gathers in its record's `warm` `STONE_TAKES` seconds for each it burns, up to `fire.keeps_heat`, and its fire out it goes on
  warming while they run down (`_cool_stone`, `stone_warmth`, `Warmth.strength`): saved, told with the fuel (`fuel_changed`),
  shown dim on the button's strip and in its hint. The furnaces (kiln, forge, bloomery) are such fires in a hearth of their
  own (`is_hearth`), set down cold (`fire.start` 0): only while one burns is anything made at it
  (`works_at`, which `stations_near` asks, wants it `lit`), of what is laid into it (`left_at`, [station-loads.md](station-loads.md)); its flames and light are at its item's `flame` (voxels of its model, turned with it;
  the light `light_lift` over them and `light_out` before them, a fireplace's before its mouth, `Props._add_fire`), and its model's voxels marked glowing (`GLOW_ALPHA` in the
  PNG, `VoxelModel.glowing`) are cold soot while it is out (`VoxelModel.cold`, `Props._model_of`); solid through `WorldData.blockers`; a new world starts with the start
  camp at the spawn (`start_camp` by `Starts.START.camp`: a campfire, a chest — the patch of the chest's
  bundle; an occupied place — a tree, a slope, water — is replaced by the nearest level free one within
  `CAMP_REACH` cells, `camp_spot`: first at the spawn's level, then within `CAMP_RISE` levels, then at any;
  first only under the open sky, nothing `CAMP_SKY` levels over it or along the view's line south of it,
  `_open_above`, so no crown hides it; none in the benchmark's world, `BenchLand.starts_camp`); nobody set it
  down (no `by`), so a server tells every player of it wherever they are (`of_start_camp`), and there that camp is
  everyone's and nobody takes it away (`camp_things`, [respawn-pvp.md](../territory/respawn-pvp.md)).
  The button «Give tools» («Testing») gives `Items.best_kit`: the best tool of each class, light and the
  biggest bag for the back, put on at once. The signals `added`, `removed`, `lit_changed`, `fuel_changed`,
  `cell_changed`; on a client's copy also `renewed` (a thing known from afar told in full, or found to be of the player's
  team). `record` is all of a thing (the save, a client that holds its chunk), `far_record` what the map shows of it and its
  `set_day` (a client that does not, [client.md](../network/client.md)); `in_chunk` the things and lights of a chunk (`_chunks`,
  `_light_chunks`). Light (an item with `light` without `prop`: a torch, a candle, an oil lamp, a lantern) is placed on one
  cell before oneself (`lights`, `put_light_from_bag`, `light_spot`, `take_light`; the
  request `light_put` [id, top]), or in the build mode's tab «Light» where it is carried, within reach (`put_light_at`,
  `light_put` [id, cell, top, turn]: that cell or a level off, `light_put_spot`; both through `_light_down`;
  the bag's narrow button enters the build mode with a light, `put_light_from_bag` stays for the request): not solid, burns down its `burns` seconds in place (`step`, the session's
  step), and one taken back by a tap carries the burnt part away into `Character.burning`. One with `heats` (the soapstone
  lamp) warms a little beside it (`Warmth.lamp_heat` over `heaters`). A light whose item
  has `light_hangs` (backlog 2з item 4: torches "wall"; lanterns, oil and glow lamps, the firefly jar "both")
  also hangs: tapped on the side of a wall in the build mode it hangs on that wall, on the underside of a ceiling
  from it (`BuildMode.hang_of_hit`; the camera never shows that underside, so with a light that may hang from a
  ceiling in the hand the build bar shows «на пол / под потолок» over its panel, and «под потолок» hangs it from the
  ceiling over the floor cell tapped, `BuildMode.hang_up`, `light_aim`, CEILING_REACH cells up; the record's `hang`: `HANG_NONE`, 1–4 the wall on side `SIDES[hang - 1]`,
  `HANG_CEILING`; `hangs_on`, `light_put_spot`/`put_light_at` with a hang take only that cell, `light_put`'s 5th
  argument; moved, it keeps hanging where its wall or ceiling goes on, `moved_hang`). Its model is drawn with
  its iron (`VoxelProps.hung`: a torch leaning out of a ring on a bracket, a box on an arm's hook, from a ceiling
  on a chain, with no plate over it, for the ceiling is seen cut away; `Props._hung`); the view in layers leaves it whole
  in the player's room (`layer_keeps_light`, [rendering/rules.md](../rendering/rules.md)). A thing that has `light_hangs`
  and gives no light (`Placed.hangs_only`: the hanging baskets of flowers, bundle `plants/hanging_basket`, eight items: pied and
  of the seven colours of the sown flowers) is such a light that never stands and does not burn: the build mode always looks for
  the ceiling over the cell tapped, and it needs a free cell under its own (`_hangs_free`). Its model hung is its own,
  `<model>_hung`, by its top, on a wall only its front half. Its `bare_model` is how it looks outside in winter:
  each client works that out (`src/client/game/hanging_flowers.gd`, by a `Rooms` of its own: in a shut room it blooms all
  year, `rooms_test`), nothing of it is saved or sent. A light that lost its ground, wall
  or ceiling falls (`_fall_light`): it lies as a
  thing to pick up on the ground below, what it burned lost (a floating one is just gone). The lights' records are in the same
  `to_list` and the signals `added`/`removed`, marked `light`.
- Rain catchers (`rain_water`: a hide on posts `tools:rain_catcher` 240, a barrel `tools:rain_barrel` 120, a drip barrel
  `tools:drip_barrel` 150): a
  record's `water`, saved; `Placed.step` fills it under the open sky in the rain (`RAIN_CATCH` a second in a
  downpour, `_catch_rain`), twice as fast under the edge of a roof and on, `EAVE_AFTER` as fast, while it still drips after the rain (`src/shared/world/eaves.gd`,
  `Clock.dripping`), the copies learn it by `water_changed` (the event `prop_water` each `WATER_TELL`). A tap
  (`prop_drink`, paced, the land's «chests» right) drinks a gulp with an empty hand or fills the empty vessel in
  hand or tops one up (`draw_water`); on a drip barrel (`drips`, `is_drip`) a vessel of fresh water that keeps an amount
  or a full watering can pours in instead, as much as there is room for (`pours_into`, `_pour_in`; a can pours
  `CATCH_FILL` by its wear), and the barrel waters the beds round it (ActionsFarm `auto_water`); the hint shows how full it is; `Props._with_water` draws the water in the
  hollow of the model (the voxels each layer shuts in), in `WATER_STEPS` steps.
- Wells (`draws_with`: `tools:well`, 2×2, drawn with `tools:bucket`): no record of water, they never run dry. A tap
  (the same `prop_drink`, the «chests» right) with the bucket, empty or full, in the bag drinks one's fill and tops up
  every vessel of fresh water in the bag, the empty ones filled (`draw_from_well`); without it «a bucket is needed».
- What stops nobody (`is_soft`: a cup, a ball, an ivy) takes its cell, so nothing else goes there, but no body (`world.blockers` holds
  an empty list for it).
- Cups for a tree's sap (`taps`, `is_cup`, `Placed.ON_TRUNK`; the rule in `taps.gd`, [interaction/hands.md](../interaction/hands.md)):
  hung with a knife in the bag at the foot of the nearest grown trunk that gives sap within `TRUNK_FAR` cells of the aim
  (`sap_trunks`, `sap_of`), on the side the view shows, else beside, a cup a trunk (`cup_on`; no room: `why_no_trunk` says
  why); the ghost and a move go by the same `_trunk_spot`. The record's `sap` is the portions in it (saved, told by
  `prop_water`), `sap_in` the whole ones; its model changes with them (`fill_models`: `<model>_1`, `_2`). A trunk is one
  column of cells and thicker than it: `src/client/view/models/bark_hang.gd` draws what hangs there out of the bark.
- Ivy (`climbs`, `plants/ivy`, `Placed.AT_FOOT`): `src/shared/game/placed/ivy.gd`. A cutting (off the wild ivy of the leafy woods, or
  off a wall) is set down in soil at the foot of a wall, its back to it, and climbs it in full in `climbs` days (`age`, by
  `set_day`), `WIDE` cells to either side and `HIGH` up; nothing is told as it grows. With a knife or a sickle in the hand a tap cuts it
  off a cell of the wall (`ivy_cut`, paced, the «build» right; `cut`), a cutting for the bag; the cells cut stay bare, kept as
  hexadecimal bits in the record's `text`; the root's cell cut, it is all gone, as when its wall or its soil goes (`step`). By walls
  older than `sprouts_after` days, on natural soil under the open sky, one comes up by itself now and then (`sprout`), never near another
  nor by a place cleared of one (`cleared`, saved as the world's `ivy`). It harms nothing and does not wear.
  Drawn by `src/client/game/ivy_view.gd` (a mesh an ivy, made `BUDGET` microseconds a frame, the old one shown meanwhile; anew when the wall,
  what hangs on it, the day of a growing one or the look of the year changes) with `src/client/view/models/ivy_model.gd`: the stems and leaves
  worked out from the root's cell and the wall alone, round windows and doors, red in autumn, bare in winter (`year`).
  Tests: `ivy_test.gd`, `security_test.gd`.
- Trellises for grapes (`trellis`, `plants/grapes`): `src/shared/game/placed/vines.gd`. A row trellis (2 cells wide, set side by side one
  at a time), a lattice on a wall (`wall`) and an arbour walked under (`arch`). A tap on a bare one with a cutting in the hand (`vine`; off
  the wild vine of the leafy woods and the floodplains) plants it (`Vines.tap`, the request `prop_pluck`, paced; the «build» right; soil
  under it, not in winter); the record's `text` is then "<grape>|<day planted>|<day last picked, -1>". All else is worked out from it
  and the clock (`stage`), so nothing is told as it grows: grown in the grape's `vine.grows` days, ripe from the middle of summer to the end
  of autumn, again `vine.ripens` days after a picking, bare in winter, alive again in spring, with no watering. A tap on a ripe one picks
  `vine.gives` bunches for each harvest it bears (`trellis`; the «harvest» right), the farming skill adds one now and then and betters them;
  with a knife, a sickle or shears in the hand a cutting comes too. A trellis with a vine is not moved; taken down, it gives the cutting back.
  Drawn as the model `<model><stage's end>.png` (`Vines.ENDS`, the ripe ones in the grape's colour): `src/client/game/vines_view.gd` looks
  at the planted ones once a second and has those that changed drawn anew (`Props.look_changed`). Juice turns to wine in the fermenting
  barrel and wine to aged wine as cider does (`ferments`). Tests: `vines_test.gd`, `security_test.gd` (`_test_trellis`).
- Little fruit trees in tubs (`tub`, `plants/tub_tree`): `src/shared/game/placed/tub_trees.gd`. A tap on an empty tub (of planks with iron
  hoops, of clay or a plank box, 2 by 2 cells) with a fruit's seed or pit in the hand or the bag (`tub.fruit`) plants it (`TubTrees.tap`, the
  request `prop_pluck`; the «build» right), at any time of the year and on any floor; the record's `text` is then
  "<fruit>|<day planted>|<day last picked, -1>|<1 in a shut room>", and the stage is worked out from it and the clock, as a vine's: grown in
  the fruit's `tub.grows` days with no watering. Outside it blooms in spring, bears from the middle of summer to the middle of autumn (a
  `tub.evergreen` lemon till winter), sleeps in winter and wakes in spring; in a shut room it blooms and bears all year, again
  `tub.ripens` days after each picking (`tub.gives` pieces; the «harvest» right). Which trees stand in a shut room only the server
  knows: the session's step looks at each every 2 seconds by `Rooms` and changes the record when one comes home or has been out for
  some five minutes. The tub is moved and taken up with its tree: the text goes with it through the bag. Drawn as the tub's model with the
  tree's, `tub_tree_<fruit><TubTrees.ENDS>.png` in the tubs' bundle, put into it (`VinesView.in_tub`). Tests: `tub_trees_test.gd`,
  `security_test.gd` (`_test_tub`).
- Balls (`ball`, `tools/rubber`): `src/shared/game/placed/balls.gd` — a step of the session: whoever walks into one kicks it their way,
  the faster the harder, at most `ball` world units a second; off one who stands it bounces softly; a stranger kicks on
  another's land where they may open doors, its owner everywhere. `ball_roll.gd` — how it goes, the same steps on the
  server and in the picture: over slopes, not up a step, off walls and shut doors, round trunks, never into water or off a
  brink deeper than `FALL_MOST`, only over land made whole. Its record stays where it lay till it comes to rest in the
  middle of a free cell (`Balls.resting`, `Placed.roll_to`: one gone, one set down). A kick is told once (`Placed.kicked`,
  the event `ball`), and `src/client/game/ball_view.gd` (owned by Props) rolls the model by the same steps, turning over, pressed as
  the view draws lengths (`_pressed`: a true ball looks an egg), its culling box fitted anew as it turns (`Props.fit`).
  A tap takes it back into the bag.
- Clocks (`strikes`, the tall clock of `tools/mahogany`): a tap reads the time to five minutes, by night and under clouds too
  (`Gathering.clock_reading`); its pendulum and its strokes: [time-weather.md](../time-weather.md).
- Signs (decision 183, the bundle `tools/signs`: a sign, a pointer, a board for a wall) — things with
  `sign_lines`: the text in the record (`text`, lines through `\n`; `Placed.sign_text` cleans each like
  `Protocol.clean_text` and cuts to `sign_lines` lines by `sign_width` characters; a line that is a whole key, up to `SIGN_KEY_MOST`, stays whole, or the test world's long keys showed broken; one an older save cut gets its end back, `Lang.mended`), `write` and `turn_sign` (a
  quarter turn; a board on a wall is not turned) — by the right «build», the requests `sign_write`,
  `sign_turn`; a changed sign is placed anew (`_renew`: `removed`, `added`), so the copies and the save get it
  as an ordinary thing. Whatever changes a thing where it stands (dyed, hung with a wreath, a thing set on it) goes
  through `_renew`, by the thing's own record (`record`, `more_of`), so what it holds, says and who made it stay. A board (`wall`) is placed only at a wall (`ON_WALL`: a solid cell next to it at the
  same level) with its back to it (`wall_turn`: the wall behind the cells it fills, not behind its north-west cell,
  so in a corner a wide one keeps to the wall it is put to). A taken sign carries the inscription away: `Placed.take_up`
  puts it into a bag cell as the sixth field (`Inventory.text_of`, `[id, n, worn, null, q, text]`), such a
  stack combines only with the same inscription, is not mixed in sorting, is saved, lies on the ground
  (`drop_data` with `text`) and in a chest; `_set_down` places the sign with this inscription. In the bag
  window the name has «· with an inscription». A tap on a sign opens the window `src/client/ui/things/sign_window.gd`
  (the line fields, «Save», «Turn», «Close»; without the right to build — only the text), the text above a
  sign is drawn by `src/client/view/models/sign_labels.gd` with a frame and the letters of notices (a panel on the
  interface layer above the sign's top on the screen) while the player is within `Placed.SIGN_READ` (3) cells,
  only the nearest sign's or cross's (several a cell or two apart piled their panels up); while the window is
  open there are no inscriptions. The line fields are shared input fields (`TextField.fit`:
  the caret, switching the tab; [ui.md](../ui.md)). The test setting «Key log» («Debug», off by default) outputs
  under the window's buttons the page's log of keys (`KEYS_LOG`: who has the focus, keys, input).
- Paintings (backlog 2в item 10, decision 210, the bundle `tools/paintings`: canvases 8×8, 16×8, 8×16, 16×16, 32×16,
  16×24, 32×24, 48×32, 32×48 and 64×40 points) — things with `canvas.width`/`canvas.height` hung on a wall as a board is (`wall`; a canvas
  wider than a cell lies along the wall: `_backed` picks the turn with the most solid cells behind it), the
  picture's bottom row at voxel level `canvas.at` of the model. The picture is the record's `text`
  (`src/shared/game/people/picture.gd`: the dyes used by id, `;`, a letter a point from the top left, `.` bare linen,
  then `;` and the frame's letter when it is not the first of the item's `canvas.frames`; a point is 1 + 3 × the
  dye's place + its shade, so at most `MOST_DYES` 21 dyes; `Picture.clean` reads it and writes it back, a letter
  that is no point, a dye there is not or a frame the canvas has not is bare or the first; `Placed.sign_text`
  hands a canvas's text to it). A dye paints in its `paint` shades (plain red, pink, yellow for a picture),
  else in its `dye` ones; the palette lies greys first, then the colours round the wheel. `Placed.paint` (the request `paint`, `Requests.PAINT_MAX`, paced) — by the right «build»; a portion of
  each dye the new picture paints with and the old one did not is taken from the bag (the user's picks 3А, 5А),
  a missing one is told (`[paint_needs_dye]`) and nothing changes; the canvas is placed anew as a sign is. A
  canvas comes from the workbench painted with its `canvas.picture` (`Picture.made`, `Workshop._receive`; drawn in
  `tools/art/things/painting_art.gd` as letter grids, a letter a dye shade, redrawn in more detail 2026-12-18; written into the data by `tools/art/make_paintings.gd`; user 2026-12-16: cleared and
  painted anew at will). Taken down it keeps its picture in the bag like a sign's words (`Inventory.TEXT_MOST` holds the largest). A point
  is a voxel and a pixel of the world: `src/client/view/models/painting_model.gd` lays the picture on the linen's face
  (z 0, one layer drawn by `tools/art/voxels/voxel_art.gd` `canvas`) and the frame a voxel round it and a voxel out
  (user 2026-12-16: thin), in the colour chosen, outside the model's square (drawn, takes no cell);
  `Props._model` keeps a model a picture. A tap opens `src/client/ui/things/paint_window.gd` in the sign's place
  (`Hud.sign_window`), a head with the cross in the corner (over unsaved changes a second tap), the grid over the
  rest upright and beside it on a wide screen (`layout`): the grid
  (`src/client/ui/things/picture_grid.gd`: paint and wipe with a brush 1–3 points wide, fill, take, line, rectangle
  and oval outlined or filled, each stroke undone and redone, Ctrl+Z/Y), undo | redo and clearing (a second
  tap), the palette of every dye's three shades (one neither in the bag nor on the picture is dim and not
  taken, user's pick 4А), the frame's colours, what the picture will cost, copy | paste as text, the pictures kept on the device
  («Мои работы на устройстве», [../ui/screens.md](../ui/screens.md) «Editors») and
  «Сохранить» (green once the canvas holds the picture sent, `Placed.added`; amber at the next change); without
  the right to build only the picture. Shot flags `paintings`, `paintings-west`, `paintings-window`
  (`places.gallery`).
- **One set of tools** (user 2026-12-31): `src/client/ui/things/paint_tools.gd` (`PaintTools`) is the two rows of tools and
  the look of the colours for every editor that draws on a grid: the painter (a book's cover, a mosaic), the model editor
  (`VoxelEditor`), the chalk on a wall (`SketchDesk`). An editor leaves out a tool (`without`) or adds its own switch
  (`extra`); a new one takes these rows, never its own. Colours are squares filled whole, the picked one ticked
  (`ColorPick.paint`, `small`), a column a colour, its three shades from the top.
- **A canvas in its place** (user 2026-12-31): the house in the painter's head shows a picture or a hung rug on a wall, a
  rug on a floor, a banner before a house in place of the grid, with four walls and day | evening to choose from
  (`src/client/ui/things/room_view.gd`, `RoomView`). The room is drawn by hand into an `Image` from the game's own voxel
  models and materials, a voxel a pixel in the game's view: no 3D, no shader to build. It is drawn once (~30 ms on a PC);
  only the canvas is laid over it anew. A mosaic and a book's cover have no room. Shot `paintings-window-room`.
- Photos on canvases (backlog 2аг line 11, the user's picks 2026-12-29: larger canvases, a photo's own colours, a button of
  the photo mode, a canvas and a portion each of red, yellow and blue): any canvas with `photo_needs` (what it takes) takes
  a picture of the photo mode ([../ui/hud.md](../ui/hud.md)). Its text is a picture's whose list names, in place of dyes,
  threes of colours of its own (`#` and 18 hex digits, `Picture.is_ink`, at most `PHOTO_INKS` 16: 48 colours); dyes and
  such colours are never on one picture, and rugs, banners and books keep none (`Picture.clean`). The request `photo_print`
  ([slot, text], `src/shared/game/people/photo_print.gd`) puts it on one canvas of the bag nothing is painted on
  (`Picture.untouched`: bare or as the workbench made it). On the wall `Placed.paint` lets its frame be changed and the photo wiped
  off, no new colour of its own come (`PaintWindow.photo`: the grid shown, the frames, the bin, «Сохранить»).
- Woven rugs (backlog 2г item 25, the bundle `tools/woven_rugs` and the 2×2 `rug` of `tools/furniture`: rugs
  16×16, 16×8, 24×16, 32×24 and a runner 32×8 points, cloth at the loom) — canvases with `canvas.fringe` and no `wall`:
  they lie on the floor (`Picture.lies`), the picture on the model's top face, row 0 at its north edge, and
  `PaintingModel` draws a fringe at their short ends instead of a frame. They come woven with a pattern
  (`canvas.picture`, `tools/art/things/painting_art.gd`) and are painted as a canvas is. A bare rug's text is ";"
  (`Picture.clean`): a rug text with no ";" is an old rug's from before rugs were canvases (user's pick 5Б), "" or
  the dye a vat dyed it, and it gets its pattern with that dye for the pattern's first. In the build mode a rug
  tapped onto the side of a wall (a face, `Placed.put_as`) is set down as its `hangs_as`, a `wall` twin hung like a
  canvas with its fringe and no frame (user's pick 6Б); taken down the twin goes into the bag as its `lies_as`
  (`taken_down_as`) with its pattern. Shot flags `rugs`, `rugs-west`, `rugs-window` (`places.rug_room`).
- Mosaic floors (backlog 2ад item 6, the bundle `tools/mosaic`): tiles of 1×1, 2×2 and 4×4 cells (`mosaic`, `Placed.is_tile`)
  that rest `ON_FLOOR`: their cells are the solid cells of the floor itself, so they lie flush with it in any floor of any world,
  take no room (no `blockers`; `tile_cells` holds them, one tile a cell) and things, blocks and bodies stand on them. No slabs,
  slopes, trunks or water; ground under one is levelled, grass there becomes bare earth. `_floor_spot` lays the next edge to edge with the tiles and walls round
  the aim, `_floor_turn` turns a 1×1 with its back to the wall beside it and to both in a corner, another as its neighbour of the
  same kind; a turn given by the player is kept. They are laid at once, never by the blueprint, and a copied building leaves them
  out. Each step looks at a few of them (`_fall_tiles`): one whose floor is gone lies there to be picked up, its picture kept.
  A tile is a canvas whose picture is laid of pebbles (`Picture.is_mosaic`, items with `pebbles`), not of dyes: a handful a
  colour, the shade of each pebble goes by its place (`Picture.pebble_shade`), the text names the middle one. Its ready patterns
  are `canvas.patterns` (`tools/art/things/mosaic_patterns.py`). In the build mode a tile held opens the menu, its first row the
  pattern (`PaintWindow`); with anything but a tile in the hand it is plain floor, and out of the build mode a tap walks over it.
  The next tiles of the kind a player lays bare get the pattern they gave the last one, its pebbles taken from the bag
  (`Placed.floor_patterns`, not saved).
- Team banners (backlog 2г item 26, the bundle `tools/banner`: a banner 16×12 on a pole, a great one 24×16 on a taller
  one, a wall flag 12×8 on a rod out of a wall; user's picks 2026-12-17) — canvases with `banner`: neither hung as a
  painting nor lying as a rug (`Picture.lies` is false), they come bare from the workbench and are painted at a tap as
  a canvas is (`Placed.paint`, the paint window). `Placed._set_down` sets one only where the setter may build and on
  land claimed (`Territory.claim_at`; else `[a_banner_stands_only_on_your_land]`). The model is the pole
  (`tools/art/voxels/voxel_garden_art.gd` `banner`, `wall_flag`); its cloth is drawn apart (`src/client/view/models/banner_model.gd`:
  the picture a voxel thick, columns pushed across by a wave growing to the free end, 3 strengths × 6 phases, in still
  air folded by the pole and sagging) and hung by `GardenDecor` from the item's `banner_hoist` (turned with the thing),
  turned downwind (`KiteView.air_at`: none under a roof; a wall flag swings at most `WALL_SWING` from straight out of
  its wall), its phase running faster the harder it blows, each of its frames made when it is first shown (`_cloth`: all
  at once they stop a frame). The minimap and the map draw each as a little flag in the
  colour of the land's owner (`Minimap.draw_banners`), a stranger's for everyone who saw it. Shot flags `banners`, `banners-calm`,
  `banners-gale`, `banners-west`, `banners-south`, `banner-sizes`, `banner-sizes-north`, `banner-wave`, `banner-map`.
- Cases for insects (backlog 2г item 12, the bundle `animals/insects`: a case of 6 places, 3 in a row, and a frame
  of one) — things with `pins` (and `pins_across`) hung on a wall like a canvas (`wall`). The insects pinned are
  the record's `top`, a place an item with `insect` or "", a fine one with its size and finder: "<id>|<size>|<finder>"
  (`Specimens.joined`; `_set_top` keeps only insects there, the case's `pins` places). A tap with an insect in the hand pins
  the finest of its kind in the bag in the first empty place (request `PIN_TAP` [cell], paced, `Placed.tap_pin`, where the land
  lets the tapper build); any other tap opens the card of the insect under the finger ([cards.md](../cards.md) «Collections»;
  `pin_action`: "pin", "look", ""; `Gathering._pin_near`). It is taken off by «[unpin_insect_n2]» in the case's own card (a held
  finger): `PIN_TAP` [cell, place], `Placed.take_off`; taken down, the case gives them all back as a table does. A fine one's
  cork, and the frame of a case of one, are of its grade's metal. `src/client/view/models/insect_case.gd`
  stands each insect's flat model (its `model`, lying, head north) up on the cork back (`tools/art/voxels/voxel_insect_art.gd`
  `insect_case`: places `SLOT` voxels each and a voxel over them, from `CASE_AT`), head up (no labels, user's pick 2026-12-17), and
  puts a dark frame a voxel round and out, a glint of glass in a case's corner; `Props._model` keeps a model a set
  of insects. Shot flags `insects-room` (`places.insect_room`), `insects-net`, `insects-bag`.
- Trophy boards (backlog 2г item 16) — an item with `trophy_board` (`animals:trophy_board`, hung on a wall) holds one
  trophy fish (Fishing.trophy_text) as its `text`: "<fish id>|<grams>|<angler>" (`sign_text` keeps only a fish with a
  `trophy` weight and a whole number of grams; `trophy_of` reads it). A tap (request `PIN_TAP` [cell], the same as a
  case's, paced, `Placed.tap_trophy`, where the land lets the tapper build) holding a fish whose trophy is in the bag
  hangs the heaviest of them (`best_trophy`), the one there going back into the bag, but not a lighter one
  (`trophy_action`: "hang", "lighter", "look", ""); an empty hand opens its card; the board's own card takes it off (`PIN_TAP`
  [cell, 0]); taken down, the board gives its fish back apart. `src/client/view/models/trophy_board.gd` mounts the fish seen from the side on the shield
  (`tools/art/voxels/voxel_art.gd` `trophy_board`), its rim and plate of the metal of the trophy's grade, in the colours of its own model; `SignLabels` tells its fish, weight and
  angler over it like a sign's words. A trophy of a beast (`Specimens.of_beast`) hangs there too, "<item id>|<size>|<who found it>" or "<item id>|0|" an
  ordinary one: a larger one of its kind takes its place, another kind's always does; its own model for the board, `<model>_mounted`
  (`tools/art/voxels/voxel_trophy_art.gd`), is stood up over the plate. A case or a frame for insects takes them as well (`Specimens.pinned`). Shot flags `trophy-room` (`places.trophy_room`), `trophy-bag`.
- Aquariums (backlog 2ад line 9, decision 409, bundle `tools/aquarium`) — a thing with `tank` (how many fish it holds) keeps
  them in its `top`, a place an id; `tank.most` is the heaviest kind let in (kg, 0 any), `tank.room` the box of the model the
  fish swim in, in its voxels [left, right, lowest, highest, back, front]. A tap (request `PIN_TAP` [cell], the same as a
  case's, paced, `Placed.tap_tank`, where the land lets the tapper build) with a fish in the hand lets one live fish in
  (`is_tank_fish`: a swimming catch of the group `fish`, so no crayfish; `Fishing.live_slot`: caught within `ALIVE_DAYS`, as
  for a pond; never a trophy), with an empty hand takes out the one tapped (`PIN_TAP` [cell, place], `take_off`), alive as
  if just caught; taken down, the tank gives all its fish back. They need no care, never die, and sea and river fish live
  together (the user's picks). On screen `src/client/game/aquariums.gd` swims them: slabs a voxel thick made of the fish's own
  side picture, one mesh a frame and only near the player; `swim` is a pure function of the time, so nothing is sent. The
  models (`tools/art/voxels/voxel_tank_art.gd`) have no front pane: `VoxelModel.glass` dithers, and would hide the fish; the
  fish carry `ChunkMesher.ROOM_VOXEL`, as the room's things do, else the view in layers cuts them. Shots `aquariums`,
  `aquariums-turn`, `aquariums-night` (`places.tank_room`).
- Mirrors (the bundle `tools/mirrors`: bronze, an oval, and silver from two bars by a smith, glass from glass and planks,
  all at the workbench; user's picks 1А 2Б 3Г 4Б 5А, 2026-12-20) — an item with `mirror` [left, bottom, width, height] of
  its glass in the model's voxels on its front face (`mirror.round` an oval, `mirror.tint` what the glass tints), hung
  on a wall like a canvas (`wall`; `Placed.is_mirror`). `src/client/view/models/wall_mirrors.gd` draws the player and the other
  players standing within `REACH` in front of a mirror near the view on its glass (at most `MOST`): a copy of the sprite
  with `shaders/sprite_wall_mirror.gdshader`, the frame of the way the figure faces turned back across the glass and
  flipped (`seen_frame`), each corner of the upright picture moved along the view's line onto the glass's plane, so it
  lies on the glass at any camera turn and what stands in front covers it; only the figures are drawn again, nothing of
  the room. A figure farther off is seen a little deeper (`DEPTH`, not a real mirror's full depth: the whole figure shows
  in a mirror a wall high). A tap opens `src/client/ui/things/mirror_window.gd` (the figure without its hat and rows of the hair
  style, hair colour, face and what is worn on it, `Looks.MIRROR`); «Сменить» sends request `mirror_looks` [cell, look]
  (paced, a mirror within reach, `Placed.at_mirror`: `Looks.at_mirror` takes only those fields, each among the options,
  the body, skin and eyes stay; a new hair colour takes one dye of its colour, `Looks.hair_dye` from player.yaml's
  `hair_colour` `dye`, any dye when that one is not in the game). The character tells of it (`state_changed`): the own
  client gets it in `YOU`, the others in `PERSON`. Shot flags `mirror-room`, `mirror-room-far`, `mirror-room-turn`
  (`places.mirror_room`), `mirror-window`, `mirror-window-nodye` (`mirror_window`).
- The carved pole (the bundle `tools/carved_pole`, by hand of six logs, Chopping 9; user's picks 1Б 2А 3Б 4А, 2026-12-29) —
  an item with `carvings` (the beasts to pick from), `carvings.titles` (their names) and `carvings.most`. What is cut on it is its
  text, as a sign's words are, so it goes with it into the bag, the chest and a save: the beasts from the lowest up and
  `|plain` for bare wood ("bear,owl|plain", "" the first beasts painted; `src/shared/game/people/carvings.gd`). The model is
  put together of parts, `<model>_foot`, `_<beast>` or `_<beast>_painted` and `_cap` (`src/client/view/models/pole_model.gd`,
  drawn by `tools/art/voxels/voxel_pole_art.gd`); the wings and antlers stand out of the cell, the body in the way is the
  cell alone, as high as the beasts (`PlacedStore.boxes_of`). A tap opens `src/client/ui/things/pole_window.gd`: how many beasts, the
  beast of each tier, the paint; «Carve» sends request `carve` [cell, text] (paced, within reach, where one may build;
  `Placed.carve` keeps only the beasts the item has and refuses a taller pole under a roof). It costs nothing. Shot flags
  `carved-poles`, `pole-window`.
- The stone statue (the bundle `tools/stone_statue`, of 12 cut stone at a workbench with a pickaxe, Digging 9; user's picks
  1А 2Г 3А 4А, 2026-12-29) — an item with `statue`. Its text is the beast and the stone (`"animals:bear|moss"`; `grey`, `moss`,
  `basalt`; "" the block not cut yet; `src/shared/game/people/statues.gd`). Any grown beast or bird drawn from three sides can be
  cut (`Statues.can_be`; a creature's `statue: none` keeps it out), a mod's too: the body is made of the beast's own picture as it is
  first drawn (`src/client/view/models/statue_model.gd`), from the side view for the turns that show its side and from the front
  and back views for the others; a creature's `statue: flat` has one look all round, `horn_rows` rows of its side view are two
  horns. A bear is some 7000 voxels, 9 ms on a PC, once a text and a turn. A small beast stands on a higher plinth.
  How long it is decides how many cells it takes: `statue` cells by two, the item itself (2) or a twin of it (3, 4; `lies_as`,
  never in a bag), taken by `Statues.item_for` when it is set down (`put_as`) and when it is cut anew. Antlers and tails stand out
  of the cells. A tap opens `src/client/ui/things/statue_window.gd`: the beasts met by their pictures, the rest dark; «Carve» sends
  the same request `carve`. `Placed.carve` takes only a beast of the knowledge book of who asks (or the one it is), and sets the
  thing down anew on its new cells, a cell aside where that helps; with no room it stays as it was and says so. A blueprint keeps
  the block without the beast. Shot flags `stone-statues`, `statue-window`.
- Books of one's own (backlog 2г item 27, user's picks 2026-12-17; bundles `materials/paper`, `tools/books`) —
  `src/shared/game/people/books.gd`. A blank book (`writes_to`, dyed like cloth) is written in the bag (request `book_write`
  [slot, title, own text, cover picture, parts to drop, cover's dye], paced, `Books.write`): it becomes the `book`
  item, its text the slot's (`Books.SEP` between cover's dye, author's number and name, title ≤ `TITLE_MOST`, the
  text, the cover's Picture text of the book's `canvas.width` × `canvas.height`). The text is the writers' parts
  (`Books.PART`/`PART_MARK`: number, name, text; `parts_of`, at most `PARTS_MOST`, `BODY_MOST` letters in all):
  whoever holds the book writes and changes only their own part, added at the end; the author (who wrote it first)
  alone names it, draws and recolours its cover (free, as a painting's frame) and takes others' parts away. A new
  dye on the cover costs a portion as a canvas's does (`Inventory.TEXT_MOST` holds `Books.MOST_TEXT`). A bookcase
  (`book_spots`: x, y, front, height of each spine; `Placed.is_bookcase`, `book_room`) keeps the books' texts in its
  record's `books`: `Placed.shelve` (request `book_shelve` [cell, slot]) and `unshelve` (`book_take` [cell, place])
  where the land lets one build; taken up, it gives them back. Every bookcase also shows the Library: the read-only
  `book_samples` of the book item (`Books.samples`, written by `GAME_AUTHOR`, covers from
  `tools/art/books/sample_books.py`). `Props._with_books` draws a spine a book in its cover's colour on the shelves
  the models leave empty (`tools/art/voxels/voxel_furniture_art.gd` `bookcase`, `wall_shelf`). A tap on a bookcase opens
  `src/client/ui/things/bookshelf_window.gd` (its books and the Library to read, the bag's to set there); a book opens
  in `book_window.gd` (a full window tinted in its cover's colour, `UiStyle.tinted_panel`; tabs «Обложка» first,
  «Текст»; «Место», «Дата», «Подпись» put text in at the caret; the cover drawn and recoloured in
  `book_map_window.gd`, the paint window). Shot flags `books`, `books-shelf-window`, `books-cover`, `books-write`,
  `books-write-other`, `books-read`, `books-read-text`, `books-blank`, `books-draw-cover`, `books-sample*`.
  Guest books (backlog 2о item 2): the bookcase's record keeps `guest`, a bit per place in `books` (off when a
  book is set there; the bits move with the books when one is taken). Whoever may build there switches it
  (`Placed.guest_book`, request `book_guest` [cell, place, on]); in a guest book anyone near writes their own signed
  part without taking it (`Placed.sign_book`, request `book_sign` [cell, place, text, parts to drop], both paced,
  `Books.with_part` as in the bag): title, author and cover stay; whoever may build there drops others' parts, never
  the author's. The list marks it «· гостевая»; it opens on «Текст», the switch and «Забрать» in one row for
  whoever may build there. Shot flags `guest-shelf`, `guest-owner`, `guest-traveller` (`others_land`).
  Copying (backlog 2о item 3): «Переписать» in a written book's window (in the bag or on a shelf, not the Library)
  makes a written book of the same text (cover, author, parts, page) from the first blank book in the bag, which is
  used up; nothing else is paid (`Books.copy`, requests `book_copy` [slot] and `book_copy_shelf` [cell, place], paced;
  on a shelf anyone near may, it stays there; `Placed.copy_book`).
- Notes of one's own (backlog 2о item 4, `src/shared/game/people/notes.gd`, `src/client/ui/things/own_note_window.gd`): a blank note
  (`note.to`, two by hand of a paper and a charcoal) is written in its window (request `note_write` [slot, words],
  paced): up to `note.letters` letters in `note.lines` lines, signed with the writer's number and name by itself; it
  becomes the `note` item, its text `by␞author␞words` (`Notes.make`). Only its writer changes it; anyone reads it (in
  the bag «Читать», the narrow button beside it hangs it). Dropped, it keeps its text, glints (`glint`) and is never
  picked up by the feet or with a thing tapped beside it (`ActionsGather.pick_up_near`, `pick_up`): a tap opens it,
  «Взять» on the right takes it (`gather` of the drop). Hung (`wall`, also on a tree trunk: a solid cell behind) it
  keeps its text (`Placed.sign_text` → `Notes.clean_text`), is read at a tap (`Placed.is_note`) and taken down by
  «Снять» by whoever may build there and by its writer even on another's land (`Placed.take_up`). It lies rolled up
  (`model`) and hangs flat (`placed_model`: `VoxelProps.prop` and the boxes read that model). Shots `notes-*`.
- Boards for notes (backlog 2о item 9, the "Notes" bundle: `tools:note_board` on two posts, `tools:wall_note_board` on a
  wall): an item with `note.spots` (x, y, width, height of each sheet on the model, at depth `note.front`) keeps a note's
  text a place in its record as `notes` ("" an empty place, so the rest stay where they hang). Requests `note_pin` [cell,
  slot] and `note_unpin` [cell, place], paced (`Placed.pin_note`, `unpin_note`): whoever may build there pins any written
  note while there is room, a passer-by on another's land only their own, `note.each` at once (`Placed.notes_left`); a
  note is taken off by its writer and by whoever may build there. The sheets are drawn into the board's model by
  `Props._with_notes` (a model a set of places); a tap opens `src/client/ui/things/note_board_window.gd`, a note there
  `own_note_window.gd` (`on_board`). Tests: `signs_test` `_test_note_board`, `security_test`; shots `note-board*`.
- A treasure of one's own (backlog 2о item 8, bundle `tools/cache`, `src/shared/game/placed/own_treasure.gd`): a little chest
  (`buries_to`, by hand of 4 planks and a paper) with things in it is buried from the bag (request `bury` [slot],
  `ActionsDig.bury`) where its owner stands, a shovel in the bag: under the open sky, in natural ground a shovel digs,
  where they may build, `APART` columns from any other, at most `OWN_MOST` a player. It lies in `WorldData.buried` with what
  it holds, beside the travellers' chests, and `Treasure.dug` gives it to whoever digs there first, food aged at a
  cellar's pace; grass over it is left as a trodden path (`WorldData.wear`) until it grows over. In its slot comes the map
  (`own_map`), its text the spot, who made it, the hint and a sketch of `SIDE` × `SIDE` marks of the ground, a column in
  `STEP`; the cross shows on the holder's maps as a bottle's piece does (`Treasure.spots_in`). Its window
  (`src/client/ui/things/own_map_window.gd`, the picture drawn by `map_sketch.gd`) lets its maker write the hint (request
  `map_write` [slot, words], `OwnTreasure.write`); others read it.
- On a tree's trunk (`src/client/view/models/bark_hang.gd`): what hangs on a wall (`wall`, a light hung on one) hangs on a trunk
  too, its record in the cell beside the trunk's, while the bark is drawn up to 17 pixels from the trunk's middle and
  hid it (the cell's face is 4 from it). So the client draws it `BarkHang.off` from its cell: its back out of the
  farthest ring of the bark at its levels (`WorldData.bark_at`: the look's rings as the tree stands,
  `Growth.rings_at`, its stump's, a broken trunk's, or the box of a trunk drawn by its cells), moved along with the
  lean of a palm; on a trunk thinner than its cell it stays in it (nearer, a low crown would hide it), and a thing with
  a wall behind it as well only comes out of the bark. Nothing of it is in the record, on the server or in a save: it
  follows the bark as drawn now. `Props` keeps the offset of each thing (`off_of`; the models, the light and its flame,
  the dust, the model held up in the build mode) and seats what hangs in a chunk anew once its trees are drawn
  (`seat_hung` by `ChunkStreamer.trees_drawn`: the thing came before the tree, the tree grew or was felled), told by
  `rehung` to `sign_labels.gd` and `wall_mirrors.gd`; the ghosts of the blueprint ask it themselves (`PlanThings`,
  seated as the build mode begins). Taps look for the thing there: `Gathering.target_at`, `Controls.placed_at`,
  `ghost_thing_at`. Tests: `view_trees_test` `_test_hung_on_trunks`, `save_test` `_hung_on_trunk`, `plans_test`
  `_test_ghost_hung`; shots `notes-trees*` (shot key `hung_trees`, `places.hung_trees`).
- `src/client/game/props.gd`, `src/client/view/models/voxel_props.gd` — the models of things and fire on screen; a
  placed light is a model standing (`VoxelProps.standing`: a lying torch is put on its long side) and a little
  flame with light (`Effects.add_lamp`, `flame_style`; a cold light, `cold_light`: no flame, a steady light of its
  colour; one with `flame_tint`, a torch or a lantern of volcanic sulphur: a flame and a light of that colour,
  `Effects.flame_ramp`; a candle,
  `candle_flame`, on the ground, on a table or in a hand: a still teardrop of `CANDLE_FLAME` pictures that flickers; flames and sparks,
  a hearth's and a campfire's too, burn under a roof (`Effects._indoors`), and the cut takes a flame whole by its foot,
  `particle.gdshader` `foot_cut`; one
  `glow_inside` (a lantern, a pumpkin lantern) burns low in its middle, seen through its glowing voxels: a light set down
  does not light its own model, so its glass must shine by itself; one that floats stands on the water's top and
  bobs, `GardenDecor._bob`; real light only at the `LAMP_LIGHTS` 6 nearest to the view, picked in
  one pass with each lamp's distance once, `_near_lamps`, audit REND-102; the flames farther than
  `LAMP_FLAME_REACH` do not burn; the lamps' shadow opacity is written only when it changes, `lamp_opacity`).
- `src/client/ui/bag/craft_panel.gd`, `inventory_window.gd` — the «Craft» tab (what it spends and what it holds
  in the bag, the station, tools with wear, time, by-product) and the bag window. What they ask of the rules
  (start, cancel, pause, repair, take/put out/destroy a station, the bag and chests) goes by requests
  `game.net`; a chest in a request is named by the thing's cell (`Placed.at`) — [network.md](../network.md).
  They read the copy of the workshop `src/client/net/remote_workshop.gd` (the queue and pause from the event
  `shop`, the knowledge from `knowledge`; between events the copy counts the first work's time itself so that
  the strip goes, but does not finish the work) and the copy of things `remote_placed.gd` (chests from the
  event `chest`); the player's workshop itself runs on the server (`PlayerLink`), the things — in its session.

Beehives (backlog 2в.11, bundle `plants/beekeeping`): a store whose item has `hive` is indexed in `Placed.hives`
and grown by `src/shared/game/beasts/hives.gd`, a step of the session every `Hives.EVERY` seconds. An empty hive takes
a swarm (`hive.bees`, the colony item put into it) in spring and summer with the chance `1 − exp(−days /
hive.settle)` while the bloom around it is at least `hive.bloom`; a settled one adds `hive.days` combs (`hive.comb`) a
day times the bloom and the season (`SEASON_BLOOM`) up to `hive.holds`, the part of a comb kept in the thing's
`honey` (saved). The bloom (`bloom`, saved) is the `nectar` of flowering plants (`Grass.plants_on`) and blooming
trees within `hive.reach` cells, measured a few rows a step (`ROWS_A_LOOK`) and anew each `BLOOM_DAYS`. Opening a
settled hive (`Requests._bag`) calls `Hives.disturb`: outside winter, without a `calms_bees` item in the hands (a
light only lit), it stings with `hive.sting`: a wound and the illness `hive.stung`, once in `STING_GAP` seconds.
The bees of a settled hive pollinate what grows within its `hive.reach` (backlog 2и.6): each look
(`Hives.index_pollen`) lists the settled hives by the chunks their reach comes into, and `Hives.pollen_at(col)` (through
`ActionsGather.pollen_at`, the session sets `actions.hives`) gives the most `hive.crop` and `hive.fruit` of the hives
reaching a column. `ActionsFarm.reap` gives `hive.crop` more of a bed's harvest (0.25 in both hives); a fruit
shaken off a tree (`_from_tree`) or fallen by itself (`drop_fruit`) comes with `hive.fruit` (0.5) of a fruit more
(`pollen_more`), not counted off the tree, so the fruit the client draws on the crown stays right.
The client draws bees round settled hives near the player by day (`src/client/game/bees.gd`, owned by `Props`:
a slow cloud at the entrance, a few flying to flowers on 20-second trips in steady colours, timed by the game's
clock, the `bees` hum); the client knows a colony from the chest's items.
