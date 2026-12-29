# Input and build mode

Part of [Hands and the world: digging, building, chopping, mowing, gathering](../interaction.md). Controls, build mode, farm mode and their panels.

- `src/client/input/touch/look_swipe.gd` — in the first-person view (`CameraRig.first_person`) a finger or the mouse's
  left button pressed on the world and moved past `SLOP` turns the view (`CameraRig.look_by`, `SPEED` radians a
  short side of the screen); let go before moving, it is a tap where it was pressed; held still `HOLD` (0.35 s),
  a held tap. `Controls.unhandled_input` gives it the events first; `Controls._ray` takes the camera's rays.
- `src/client/input/work/auto_tool.gd` — the right tool from the bag by itself (backlog 2л.1, decision 222; setting
  «Сам брать инструмент», `auto_tool`, on by default): `Controls.dig_at` asks `for_cell` before `DIG` — a cell the
  hand's tool cannot work (`PointerWords.cell_word` red: a tree with a pickaxe, stone with a shovel, ore too hard for
  the pickaxe), or soft ground dug slowly by bare hands, takes the best tool of the class that digs it
  (`Tools.best_of`: the strongest, then the best quality) if that one can; `act_in_front` asks `for_front` — a solid
  cell faced (feet, then head) the tool in hand cannot work, or (any hand) nothing for it in front
  (`front_kind` ""), tries a pickaxe, a shovel, an axe; `_check_hands` asks `for_gone` — a tool gone from the bag
  (broke) is followed by the best of its class. Only bare hands (and what works as them, no weapon), an axe, a
  pickaxe and a shovel are swapped (`swappable`); a light in the hand in use stays, the tool goes into the other
  hand. The hands go to the server at once (`Mirror.send_input`) before the request; nothing new in the protocol.
  Test: `save_test.gd` (`_auto_tool`).
- `src/client/input/pilot/far_tap.gd` — a tap on what is far (backlog 2м item 7, decisions 223 and 293; setting «Дойти по
  касанию», `tap_walk`, on by default): it always leads there, and what the tap is for is done once the body is near.
  `Controls.tap` with nothing under the finger the hands do something with from where they are (`Gathering.idle`) asks
  `go`, which carries out what `plan` says of that point of the screen; the pointer's frame and words read the same
  `plan` (`Controls._show_preview`, `PointerWords`), so they tell what the tap will do. Up to `TapWalk.MOST` (48)
  cells off:
  - a tree (chopped at its trunk, `trunk_cell`), a bush, a plant, a thing lying or set down: into the reach of the hands
    or of the tool in them, then the same tap again (`Controls.tap_again`, `work_again`). With what only stands (a lamp, a
    fence: no word in `Gathering.act_of`) the ground under the finger beside it is walked onto;
  - a boat: up to its hull (`_by_hull`), then sat in; water: up to its edge, to drink or fill there (`water_aim.gd`);
  - a wall, a ceiling, the bed under water, a deposit, a field's bed with work on it (`ActionsFarm.farm_kind`): to
    within `BESIDE` (2) cells of it, then one stroke;
  - ground: onto it (`STAND_ON`), and on after the finger while it stays down (`follow`: every `FOLLOW_EVERY` the column
    under it is the goal anew, without a word where there is no way; let go, the walk ends where it was going; a second
    finger, the stick, a jump or a mode ends the following);
  - what players built, and everything with food, a block or seeds in the hand: only walked up to; a tap near then uses
    the thing in the hand, or takes the wall down.

  Within `NEAR` (3.5) cells a tap is done at once: a wall, a ceiling, a bed the tool works, and the ground too with a
  shovel, a pickaxe or a hoe that works it. A net, a leister, a rod, an ice pick and a weapon that shoots go for what is
  under the finger from where one stands (`_aims`). Tests: `save_test.gd` (`_far_taps`, `_far_works`, `_tap_walk_follow`,
  `_tap_over_head`).
- `src/client/input/work/water_aim.gd` — the water a tap is for (decision 293: a finger on the water means the water anywhere on
  a lake, not only over its shallow edge): `at` asks the rules what the hand in use wants there
  (`WorldActions.water_meant`, [bag-vitals.md](../character/bag-vitals.md)) and gives the top cell of the water the hands
  go for: the one under the finger while they reach it, else the nearest to the body on the line to the finger
  (`TapWalk.columns_to`).
- `src/client/input/pilot/way_finder.gd` (`WayFinder`, the base of the chain way_finder ← tap_walk ← marker_walk ← follow_walk)
  — what the ways are made of: where the body stands in a column (`_stand`), what it swims through (`_afloat`), leaps
  over (`_leap`: up to `LEAP` cells, reckoned from the body's own pace, `_flies`), keeps off (`_harms`: lava, fire) and
  what each costs. `way_probe.gd` is the probe body: it keeps the trunks, pieces and posts it met for one search.
- `src/client/input/pilot/tap_walk.gd` — the walk itself: `start` to a point the body stands on or comes within a reach of,
  `walk_up` to what it does not stand on, till a question about the feet's place says it is near enough; where there is
  no way that near it goes as near as it can, and the caller settles whether the work can be done from there
  (`_as_near`). The way: first the straight line, then A* over columns in the box round it (a probe `Body`:
  `ground_between`, `blocked`; a step up to `CLIMB` jumped, a drop to `DROP` walked off, on the way up to a thing no
  water deeper than `WADE`, across a corner where the body fits between what is at its sides, `_slips`: between two
  trunks, not past a wall; a shut door that opens by itself as the body walks into it counts as open, `_doorway`;
  `GREED` weights the distance left; `_line_on` leaves out the points a straight line skips, so the body walks on a
  slant, its width checked by the probe along the line), `frame_usec` a frame, a line over several frames where it must
  (`_open_line`; the whole way in one stopped a phone for 0.1 s, 2026-12-23; `body_test` `_test_way_in_steps`): the
  body sets out once the first line is known, the farther ones are looked for as it walks (`_straighten`); until then
  the body walks straight at the goal as far as that line is known to be open, and joins the way from where it is by
  then, back by the column it began in when something stands between (`_first_line`). `move` is the way for
  `Controls.read_move` (the stick or keys stop it, as do a jump, a mode and another tap), `jump` jumps onto a higher
  column and over a gap of the way (`_fly`). Straight lines are taken at any slant: the straight way to the goal too is
  smoothed (else it stays a stair of columns), and corners are cut as the body comes up to them (`_cut`). Where the box
  has no way the same search goes on in a wider one (`_widen`, `WIDER`). A body in the water or in what hurts is not
  left there (`_in_danger`): with no way to the goal it goes to the nearest safe ground (`_to_safety`,
  «[walk_to_safe_ground]»), and where the search takes over `OUT_FIRST_MS` it does so first (`_out_first`; a far walk
  goes on from the shore). Stuck (no nearer along the way left) for `STUCK_TIME`, it looks again `TRIES` times, then «[cant_get_there]».
  The reaches (`reach` of the tool, cells from the body's middle; the user's picks 2026-12-28): the axe 3, bare hands, a sword,
  a sickle and a watering can 4, a pickaxe, a shovel, a scythe and a hoe 5. The axe and the hands count it to the trunk wherever
  the crown was tapped (`ActionsDig.worked_cell`); things lying or set down are taken and used within `HAND_REACH` 2.5 units,
  chests and other stores are opened, shown in the bag and crafted from within `STORE_REACH` 5 units (`Stock.REACH`,
  `Gathering.reach_of`; a station with slots is still walked up to), building stays at `Tools.PLACE_REACH` 10 cells. Tests: `save_test.gd` (`_tap_walk`), `body_test.gd` (`_test_way_from_a_wall`, `_test_walk_up`), `walks_test.gd` (slants, leaps, the wider search, out of the water);
  shots `tap-walk`, `tap-walk-round`, `tap-walk-ground`.
- `src/client/input/touch/thing_press.gd` — a finger pressed on a thing (a chest, a station, a door, a sign, a bed, what lies on
  the ground, a boat; `Gathering.target_at`), out of the modes only: what the tap does is done as the press lifts over it,
  as a button does (`Gathering.same`: lifted away from it, or over the interface, it does nothing), a far one is walked to
  then. Opened as the finger landed, the bag had the rest of the touch: its list kept the finger and did not glide to the
  chest, and the slot under the finger was chosen as it lifted (the user's report of 2026-11-27). Held still for `Press.HOLD_MS`
  (0.35 s, a ring fills round the finger) the press opens the thing's menu instead (`Hud.show_thing`, `ThingMenu`, [hud.md](../ui/hud.md)); slid off a far
  thing, it goes on after the ground under the finger. A tame animal, another player and the boat sat in are pressed the same way
  (`begin_on`: `find` tells what is under the finger). The ground, a tree, a bush, ore and a wild beast have none: a press on them
  is work that goes on while it is held. A tap that comes as the press lifts (the first-person view's, `look_swipe.gd`) acts at once.
  Tests: `save_test.gd` (`_tap_answers`, `_thing_cards`, `_chest_by_touch`).
- `src/client/input/pilot/marker_walk.gd` — walking to a marker far off (backlog 2к item 8; `extends` tap_walk.gd, the
  instance `Controls.tap_walk`): «Идти сюда» in the map's window of a marker, a place, a sign or a spot just tapped
  (`MapView._walk_there`) calls `go_to(cell, name, pin)`. The body walks a leg at a time: TapWalk's way to the point
  `LEG` (32) cells on along the straight line, looked for in a wider box (`LEG_ROOM`), standing still while it is
  looked for (`frame_goal` false: no cursor, no walking straight); where none reaches the point, to the column found
  nearest it (`_search.nearest`) when that is `MIN_GAIN` cells nearer. The next leg is looked for while the body walks the
  one before (`_leg_ahead`), so it does not stop between them. Columns with water deeper than `WADE` are not
  stood in (`Body.depth_at` of the probe, so nor is a deep sloping bed; `body_test.gd` `_test_far_walk_water`); land not built ahead is waited for (`WAIT_MS`). Each time the way is looked for (`_find`: a leg begins, the
  body is stuck), and as long as that or the wait for the land lasts, a thought hangs over the head (`_think`: `Player.think`; the
  others near are told every `THINK_EVERY` ms, `Gestures.THINK`, [body.md](../character/body.md) «Gestures»); a tap's walk
  shows none. It stops there («[walk_arrived]»), at water, a drop or a
  wall it finds no way round (`_what_blocks`), when it is hurt, at nightfall on a walk begun by day (`DUSK`), when a beast heavier than `BEAST_MASS` not near at the
  start comes within `BEAST_NEAR`, and as TapWalk at the stick, the keys, a jump or a tap. The HUD's
  `src/client/ui/hud/walk_panel.gd` (under the state) shows where to and the distance left (`Measure.distance`), its cross stops the walk, and
  sets `Minimap.walk_goal` (a dotted line on the minimap and the map, `draw_walk`). Not saved. Test: `save_test.gd`
  (`_marker_walk`); shots `walk-popup`, `walk-going`.
- `src/client/input/work/work_lock.gd` (`WorkLock`) — the lock on the action button: the work it is at goes on by itself; with it
  `self_care.gd` (`SelfCare`: a tool sharpened, a light taken in the dark, a wound bound up by itself) and `follow_walk.gd`
  (`FollowWalk`: after another player; `extends` marker_walk.gd, and is what `Controls.tap_walk` holds):
  [work-lock.md](work-lock.md).
- `src/client/input/controls.gd` — keys, mouse, touches; `hands` (the item in each hand, `active` — the hand
  at work), the panel (the first `Inventory.HOTBAR` cells of the bag), brushes and strokes, the action button.
  One cannot build in the normal mode: a block or thing taken from the panel or the bag turns build mode on.
  `pick` is the cell under a finger, `pick_work` the one the hand works there: the same, but the ceiling where a tunnel's dark
  slice shows over the head (`docs/systems/rendering/rules.md`).
  It holds the modes' strokes like the rest (`stroke` with `plan`), and what they mean is decided by
  `build_mode.gd` or `farm_mode.gd` (`mode()` — the one of the two that is on); `build_step` — one request
  `BUILD`, `farm_step` — `FARM_WORK`. Seeds and bushes too are planted only in farm mode. It calls the hands'
  rules not directly but by `game.net` requests (`Protocol.DIG`, `PLACE`, `PLAN`, `FRONT`, `PLANT_AT`, `EAT`),
  and by the answer plays the body's work (`_did`); so do `gathering.gd` (`GATHER`, `PICKUP`) and `props.gd`
  (`PROP_PUT`) — [network.md](../network.md). `tap` is the order in which a tap looks for what it is for: the
  gesture «Point», another player (their menu; in a duel or a fight a weapon strikes them, `WeaponAim.at_war`), the painting of one's land, a mode's stroke, an animal (one's own: what the action button does by it, `tame_main`), one's
  post, a training thing, a weapon's or a leister's aim, what is far (`far_tap.gd`), a bush by hand, a thing
  (`thing_press.gd`), a pond's work, water, and at last what the hand in use is for.
- The copy tool (backlog 2з item 7, decision 219; the user's picks of 2026-12-21: «1А» beside the drawing tools,
  «3Б» with a mirror, «5В» copies kept as a list for every world): the panel's button between the eyedropper and
  the pencil, `set_copying` / `copying` (`copy_on`; the eyedropper, the eraser and the roller turn it off and it turns
  them off; off on leaving). While it is on the shapes, forms and sizes give way to its group: turn a quarter
  clockwise (`turn_copy`, `copy_turns`), mirror east for west (`mirror_copy`, `copy_mirror`, `Plans.mirrored`), forget
  the copy chosen (`drop_copy`, asking first); the palette's tabs go and its cells show the copies kept
  (`BuildBar._show_copies`): the first a frame, «a new copy» (`select_again`, `copy_index` -1), then each copy, the
  newest first, by its commonest block and its count (`choose_copy`). The copies are kept on the device, apart from
  the worlds (`src/client/input/building/build_copies.gd`, user://building_copies.json, `BuildCopies.MOST` 20, as
  `Plans.copy_to_plain`), read when the tool is first turned on. With «a new copy» a stroke (`_copy_stroke`) takes one
  off the box of columns drawn from the surface tapped (`Plans.capture` on the client's copies of the world, the
  things and the blueprint; its ground lit by `show_sheets`; a toast counts it; `add_copy` keeps and chooses it); with
  a copy chosen, the copy mirrored and turned (`copy_turned`) follows the finger, its middle over the cell pressed
  (`paste_at`; a level lower when it lay in the ground, `sunk`; over water a ready blueprint with «down» blocks lies on
  the surface, `Controls.pick` with `water`, and they go down to the bed, any other copy on the bed), its blocks drawn as their ghost will stand and its
  things' cells white (`src/client/view/marks/copy_ghost.gd`, `PlanView.show_copy`), those it cannot go on as the cursor's
  red boxes, and let go it is sent as `PLAN_COPY` (`Plans.pack`, with «Земля под фигурой»), as often as wanted.
  The ghost held is meshed a few columns a frame from the moment the copy is chosen or turned
  (`PlanView.prepare_copy`, asked by `BuildMode.update`), its body once a copy and turn, then only moved; its foot,
  the levels of a ready blueprint's «down» blocks and the piles under them, again where the ground under the finger
  asks for other piles, the foot before it shown meanwhile. It knows a copy by the dictionary itself, so what is
  shown each frame must be the one `copy_turned` keeps, never one made anew: `Plans.founded`'s was, and no blueprint
  with a foundation showed under the finger (2026-12-22; `save_test` `_held_blueprint`). What lies under the copy, its
  piles and the red cells (`_found_at`: `Plans.piles`, `Plans.unfit`), is kept in the stroke and looked for again at
  the next cell, and every `HELD_AGAIN_MS` while it stays.
  The copy tool's palette has tabs (decision 231, `BuildBar._show_copy_tabs`, `copy_tab`): the ready blueprints by
  kind (`Blueprints.KINDS`: «Жильё», «Хозяйство», «Мосты и вода», «Защита», «Двор»), then «Мои копии» (the copies kept
  as above); each tab shows a thing's icon (`COPY_TAB_ICONS`: door, workbench, boat, gate, lantern). Under a kind's tab the cells are its blueprints by level (`_show_ready`: the picture of the block it holds
  most of, its level of building top left, faded with a toast «Откроется на уровне стройки N» until opened,
  `ready_open`); one chosen (`choose_ready`, `ready_id`) is a copy (`copied` → `Plans.ready_copy`) laid as a copy is,
  with its «down» blocks run to the ground in the ghost (`_found_at`, `Plans.piles`), and sent as `PLAN_BLUEPRINT` by
  its id. Its own buttons beside turn and mirror (`_show_ready_tools`): how many times a stretched one's middle is laid
  (`next_repeats`), a button a part it may swap showing that block (`next_swap`, `ready_swaps`), its furniture
  (`toggle_furnish`). A new level of building names the blueprints it opens in its notice (`level_up.gd`), and the
  knowledge book's card of the skill lists them by level (`KnowledgeBook.skill_opens`).
- `src/client/input/work/work_mode.gd` — what the build and the farming modes share (both extend it): the hands remembered on entry and given back on `leave`, the palette of the bag under a filter, the eraser, `auto`; a mode adds its hooks (`_filters`, `_in_palette`, `_show`, `_left`).
  The favourites of the bag («Избранное», `Settings.favourite`, [bag-vitals.md](../character/bag-vitals.md)) go first in
  the palettes of both modes (`liked_first`; backlog 2з items 10 and 12), in the order they were marked, before what the
  blueprint near needs and the rest, with a gold star on their cells. They are marked in the bag alone (`BagSwitches`),
  the palettes have no way of their own (the user's pick of 2026-12-23; a hold on a cell, #1703's, is gone).
- The build mode is a chain of parts (each calls only itself and the parts before it; callers preload
  `build_mode.gd`): `build_palette.gd` (constants, the shared state, the palette and what is chosen, the
  eyedropper, the shape, form, height and thickness, undo and redo) ← `build_need.gd` (what the blueprint near
  needs, `short_of`, `auto`) ← `build_blueprint.gd` (the cells of a blueprint stroke, replacing, the tap
  on the ghost of a slope) ← `build_aim.gd` (where a thing is aimed, beside one of its kind, the taps that turn
  and take things) ← `build_carry.gd` (`drag`, `second_finger`, `release`: things carried, shown only where they
  fit) ← `build_mode.gd` (`_left`, `update`, `start_stroke`). The text below names the mode as a whole.
- `src/client/input/building/build_mode.gd` — build mode (`game.build`): entry from the bag («Build») or from a panel
  cell with a block or thing, exit (the hands return what they held), the palette (`palette`, under one of
  the tabs `FILTERS`: «Blocks» / «Building» / «Furniture» / «Light» / «Decor», `tab_of`: a block by
  `Tools.use_of` "place", a thing by `Items.category`, stations and the other kinds under «Furniture»; a light
  (`Placed.is_light_item`: a torch, a candle, a lantern) is on the palette too (`on_palette`, not `builds_with`:
  from the hotbar it still goes lit into the hand), under «Light», carried and set down as a thing new from the bag is
  (its standing model held up, `Props.hold_new`; the spot `Placed.light_put_spot`; the request `light_put` [id,
  cell, top, turn], `Placed.put_light_at`); the bag's narrow button beside a light's «В руку» enters the mode
  with it (it set the light down in front before, 2026-12-20); `choose`,
  the eyedropper and a thing new in the bag show their item's tab, the tab is kept with the player), the shape, the kind of block (`form`:
  block, slope from below, slope from above, steps, then the three as a band, `band`, `form_index`,
  `FORM_COUNT`; only for a line, a plane and a square, `forms_drawn` — while the shape is a roof the button goes round
  the roofs instead, shed, gable, hipped, `roof_kind` (kept with the player; `form_of` sends it with `roof_side`: the
  slopes rise across the rectangle's shorter side, away from the player, Y turns them a quarter too; the height and
  thickness are off for a roof, which rises a level a cell; backlog 2з item 6) — the button is off for a room and for a road, `road`, whose shape button skips the room and whose height is off; a flight rises along the stroke, a stroke of one column away from the player,
  the key Y turns the next ones a quarter (`turn`, `turns`: not kept, back to 0 on entering), a tap on
  the ghost of one drawn turns it, a hold opens its menu (`turn_slope`, `take_slope`, `PLAN_TURN`, `Plans.turn_form`;
  no «turn» button since 2026-11-26); `form_of` goes into `PLAN`), the height (its own for each figure, `heights`: floor 1, line and square 3,
  cube 5 — floor, 3 rows of walls, ceiling), the thickness, draw/erase, clear; on the action button «Build» or,
  when levelling, «Level»;
  the eyedropper (`picking`, `pick_at`, the user's picks of 2026-11-26: a panel button beside the eraser, on a
  PC the middle mouse button): the next tap takes what is there into the hand as if chosen on the palette — a
  thing set down or a ghost thing (its turn kept in `kept_turns`), else the nearest ghost block, else the block
  hit, natural ones too (`block_item`: `Items.placed_by`, else `Items.dug`); once something is taken it goes
  off, the eraser too; nothing there or none in the bag (`choose`'s nag) → it stays on for the next tap (6Б);
  replacing the material (`replacing`, idea 6 of 2026-11-26): the third state of the draw/erase button,
  `next_mode` — draw → erase → replace, a paint roller, no extra button so the panel stays one row on a phone; a
  stroke begins at the block or ghost under the finger, `_replace_stroke`, takes the box of the figure (a plane
  for «flatten»), lights the blocks it will mark, `replaced_cells`, and sends `PLAN` with the 9th flag;
  the stroke (`start_stroke`, `show_stroke` — light cells will stand, the figure's legs among them, the ground cut away
  in the colour of digging ([plans.md](plans.md), «On a slope»), red ones are inside blocks or over a
  void, cells built of the chosen block already are neither (a stroke round an unfinished wall finishes it);
  it is asked every frame under a finger, but the same figure is worked out again only every `HELD_AGAIN_MS`; over the
  figure stands its size, `_tell_size` → `Hud.show_stroke_size` → `src/client/ui/hud/stroke_size.gd` (backlog 2з item 11, the
  user's ask of 2026-12-22): its sides as they lie on the screen and its height, red for one too big to draw, then its
  block and how many it takes with its legs, red past what the bag and the chests near hold over what the blueprint near
  needs already; clear of the finger and inside the screen;
  a stroke of walls — line, square, room, `Plans.ON_BASE` — begun on a wall, built, ghost (`start_hit`:
  `Controls.pick_planned`) or marked to be taken down, begins at its foot (`start_cell` → `Plans.stroke_base`,
  the user's ask of 2026-12-07); on the ground, a floor or a ceiling it begins on top, as a floor does anywhere; when erasing a box of the figure as high as set, red over the ghost in it and the blocks built it will mark
  to be taken down, `Plans.takes_down`; the earthwork's levels under it are erased too but not framed; `end_stroke` — `PLAN`;
  a room drawn with the setting «Door in a room» on, `room_door`, `build_room_door`, sends its 11th flag and gets a
  ghost door of the bag on the player's side, `Plans.room_door`, [plans.md](plans.md));
  the tab chosen says what the hand works on (`only`, `in_tab`; the user's ask of 2026-12-20, in place of
  the setting «Blocks and things apart» of 2026-12-10): under «Blocks» a tap passes through the things set
  down and the ghost things to the block behind, and the eraser leaves them (`PLAN`'s 10th argument
  `Plans.ONLY_BLOCKS`); under a things' tab a cracked block is not mended, a tap and carrying touch only the
  things and ghost things of that tab (`Plans.tab_of`), and the eraser takes only them and, under «Building», a
  fence's ghost (`Plans.ONLY_THINGS` and the 12th argument, the tab: `Plans.erases`, `Plans.in_tab`,
  `Requests._take_things_in`); a tab tapped puts its first item of the bag in the hand in use, or empties it
  (`set_filter`); in the world what the tab leaves alone is shaded (`_show_dim`: the global `build_dim` of
  `world.gdshader`, x the blocks built, y the voxel models of the things set down, `DIM` 0.65; natural ground is
  never shaded); under a things' tab (`things_tab`) the panel shows only what works on things (the user's
  ask of 2026-12-20, `BuildBar._show_panel`): no shapes, flattening, forms, height or thickness, but a
  fence's line or square (`FENCE_SHAPES`, `fence_kind`), the floor or ceiling switch with a light that may
  hang; `next_mode` goes draw ↔ erase (replacing is of blocks); a stroke of the eraser there is a plane box
  `THINGS_ERASE_HEIGHT` (4) levels high whatever shape is chosen (`stroke_kind`, `stroke_height`);
  a thing (everything that is placed: `Items.is_interior`) from the bag shows at once as the finger or the
  mouse presses over a surface (2026-11-26), hanging in the air (`Props.hold_new`, `_drag_new`) over the place
  aimed at (`Placed.put_spot`, as the server will look for it, turned best: a door or window in the plane of
  its wall by the face pressed, `face_of`, furniture with its back to a wall, what hangs on a wall with its back to
  the wall it comes to, `_hung_turn`, a ghost wall too; the latter is aimed past the cells of the crowns at the trunk
  seen under them, `_aimed`, `Controls.pick`; a door or a window aimed over a
  wall's top, before its face or by it sticks to the nearest wall cell, `Placed._wall_near`, `WALL_SNAP` cells
  round, a floor's cell `FLOOR_FAR` farther (a door over a floor by a wall goes into the wall), a door down to
  the floor, and of the spots there with every column in the wall or in a gap (`_wall_cells`: never on the
  ground before a wall too short for it, nor on a bare floor, 2026-11-27) the one with most cells in the wall,
  then aimed at a gap the fewest blocks cut (a doorway is filled as it is left), `_wall_spot`, 2026-11-26; a gap
  in a wall, `_in_gap`, keeps the cell aimed at: wall cells on both sides along a row, each
  the end of a wall going that way, not of one across it, so the middle of a small room is no gap, 2026-11-27; a door stands on a floor, built or of the
  blueprint, never in it or down to the ground under it, `_floor_cell`, `_sunk`; with no wall near a door or a
  window is not set at all: only into a wall or a gap in one, never in the open, 2026-11-26), its cells shown red only where
  it does not fit (a door, a window, a hatch, a wicket or a gate, `shown_where_fits`, is not shown at all where
  it cannot go, no room or out of reach, `_spot_new`: a new one from the bag is hidden, one carried is held in
  its own place, `_hold_home`, and let go there nothing is asked and nothing said, no `[no_room_here]`; the
  user's ask 2026-11-27;
  2026-11-23: no body over a thing that fits; a door or a window held into a wall is drawn
  in the middle of the wall where it will be, in the opening it will cut: those blocks, `cut_cells`, are drawn as
  air in the build mode, `PlanThings.hold_hole`, `ChunkStreamer.set_holes`, `ChunkMesher.holes`, 2026-11-26;
  a door shut stands halfway between the wall's faces as a window does, `Placed.shut_voxels`; a ghost door or
  window of the blueprint in a wall built stands there too, so a tap on it takes it, `Controls.ghost_thing_at`,
  and it can be carried; the model held and the ghost things are culled by their sheared boxes, `Props.fit`,
  refitted on a camera turn, so none vanishes on high ground as the camera turns); it follows the finger and is set down where it
  is let go (a stroke with `put`; `PROP_PUT_AT` with the face, `Placed.put_at`: a door or window pressed on the
  side of a wall with no opening knocks the blocks out, they fall as if dug; blocks below the level of the
  player's feet are not knocked out, so a door on the floor stands on the floor); with the setting «Things from
  the bag» on «by blueprint» (`build_things` 0, the default; the user's pick of 2026-11-26, 2А) a door, a window,
  a hatch, furniture, a station or a campfire (`Props.ghostly`: all but lights; a campfire's ghost is
  `Effects.campfire_model`, `_by_blueprint`) is not set down but drawn into the blueprint as a ghost
  thing (`PLAN_THING`, `Plans.put_thing`): held, it hangs in the ghost look (`PlanThings.material`) over the
  place found as the server will find it (`Placed.ghost_spot`; the finger aims at ghost blocks as at built
  ones, `Controls.pick_planned`), «at once» sets it down as before; let go where no place was found (`spot`
  null, a tap looked for on release) a thing from the bag asks the server nothing, so nothing is said; a ghost thing under the finger
  (`Controls.ghost_thing_at`) tapped is turned at once (`turn_ghost`: a quarter, a door or a window the other way round), held is carried as
  a placed thing is (`_drag_ghost`, `PlanThings.hold`, `Placed.ghost_move_spot`) and let go moves there
  (`_release_ghost`, `PLAN_THING_MOVE`); the eraser or its menu takes it off the blueprint (`take_ghost`, `PLAN_THING_TAKE`); a thing is aimed right under the finger, raised only `Props.LIFT` over the surface
  (2026-11-26: the lift over the finger, `FINGER_LIFT`, was taken off: a tap set things down over a wall's
  top or behind it), and once held `HOLD_MS` (or moved `_slop`, a
  `DRAG_SHARE` of the screen) a short buzz tells it is taken up (`Vibration` «lift»); a touch of a placed thing (found by
  the cells it fills under the finger, `Controls.placed_at`, not by a finger's radius on the screen as
  gathering finds it: a tap beside a door does not take the door, 2026-11-26; one hung on a tree's trunk by where it is
  drawn, `Props.off_of`, and through the crown's cells, which hang lower than its leaves are drawn)
  turns it a quarter where it stands (`turn_thing`), with the eraser on takes it back into the bag (`take`; only in this mode), and a hold let
  go where it began opens its menu, turn, move, take (`_rested`, `BuildMenu`, `Hud.show_build_menu`; «move»: the next press takes it up at
  once, `move_next`; the user's pick of 2026-12-29, there is no double tap in the game any more); a thing that moves (`Placed.movable`: a station, a chest,
  furniture, a sign, a fireplace) held the same way hangs in the air (a stroke with `prop`: `drag` each frame
  — the model is held up `Props.LIFT` over the free place nearest the place under the finger, with the «lift»
  buzz as for a new thing, `Placed.move_spot` as the
  server looks for it, its cells red where it does not fit; `release` — `PROP_MOVE`, `Placed.move`, or the model
  drops back, `Props.settle`); a door, a window or a hatch held so (`Placed.is_opening`, movable since
  2026-11-26) follows the wall under the finger as a new one does (`_drag_opening`: `_aimed`, `_aim`, `face_of`,
  `Placed.opening_spot`, held in the opening it would cut, `cut_cells`), and let go it moves
  there by `PROP_MOVE` [cell, the wall's cell, turn, face]: the server cuts the new cells and walls the old ones
  up with the blocks it had cut (`Placed.move_opening`, [crafting.md](../crafting.md)); taken it goes back into
  the bag and leaves ghost blocks in its hole, and a tap turns it the other way round in its wall
  (`turn_thing`: turn + 2, its kind's turn not kept); a tap turns a thing (`turn_thing`) and keeps that turn for its kind
  (`kept_turns`): the next ones are set down turned so (`PROP_PUT_AT` with `true`, `Placed.put_spot` `kept`)
  until the bag holds none; a thing carried (new from the bag, set down and held, a ghost thing) is turned by a
  second finger (`second_finger` from `Controls.input`, `turn_carried`, its turn kept so too; the user's picks,
  2026-11-27, 7В): a tap of it within `SECOND_TAP_MS` a quarter clockwise, the two fingers twisted a quarter each
  `TWIST_STEP` (45°) their way, a light tick each; where the thing takes its turn by itself (a door or a window in
  a wall, a back to a wall) that turn wins, so it turns only in the open; a thing one cell big tapped with one of its kind in the hand sets the next down
  beside it (`beside_kind`, `_beside`: the cell under the finger, else past the face the ray goes in by,
  `face_in`; held, it hangs there), and is taken only once the bag holds none; whatever comes into the bag
  while the build or farming mode is on (not while `auto` works, nor over a tool in the hand) has its palette slot chosen
  (`WorkMode._on_bag_changed`); a model held up never stays in the
  air: `update` drops it once the stroke is no longer on it (`Controls.dragging`), a second press releases the
  stroke first, on a touch screen the stroke ends with the last finger up, and while a finger is down only its
  own motion moves the stroke; the
  action button is
  pressed once (`auto`) and builds the whole blueprint nearby, releases after the last cell or when the blocks
  run out. The settings are kept with the player (`"build"`).
- `src/client/input/building/farm_mode.gd` — farm mode (`game.farm`), made like build mode: entry from the bag
  («Garden» for seeds, a bush, a hoe, a can with water, a sickle) or from a panel cell with seeds or a bush;
  the work (`Plans.WORKS`: till, sow, water, reap — the hand takes what it is done with; to sow with no seeds chosen
  yet, the first of the palette, a favourite when the bag has one), the figure (line or square), draw/erase (the
  palette filters «All» / «Seeds» / «Bushes» are not shown yet), clear; a stroke on the ground — `FARM`; the action
  button (`auto`; its word `button_name`: the work of the nearest mark — «Till», «Sow», «Water», «Reap» — or the chosen
  work, «Stop» while it works) does the marking nearby with the requests `FARM_WORK` and releases when there is nothing
  to do now. The settings are kept with the player (`"farm"`).
- `src/client/ui/hud/farm_bar.gd` — the farm mode's panel: inherits `build_bar.gd` (the same palette, `mode` — whose
  mode), its own row of buttons (`_make_panel`, `_show_panel`): work | figure, draw/erase | clear, «Work» (on PC
  only), exit.
- `src/client/ui/hud/build_bar.gd` — the mode's panel in place of the hotbar, in one row: buttons switched in a
  circle (the figure — `next_kind`, next to it «level»; the kind of block — `next_form`, its hint telling that
  a tap turns a lone slope's ghost, no «turn» button since 2026-11-26; the
  figure's height and the walls' thickness — a plane has no thickness; under a things' tab only undo/redo,
  the eyedropper, draw/erase, «clear», a fence's shape and a light's floor/ceiling switch, first in the row; draw/erase paired with «clear» — a
  second touch within 3 s), on PC the mode's action button (`_go`: an icon with no label, «Build» / «Work» in
  the hint, at work — paused and lit; calls `toggle_auto`, like F and the big action button on a touch
  screen, where there is none on the panel), exit; below it the palette, made as a hotbar without hands: the
  same frame, 40 px cells, arrows and finger scrolling (`_input`), the width of the hotbar (up to 10 cells,
  in portrait up to 6: its 4 + 2 hands); the clock under its right edge (`right_edge`). Over the cells, inside
  the palette's frame, a row of the tabs one button tall (queue 2з item 2), «Blocks» apart and the things'
  tabs joined (the user's ask of 2026-12-20, `_tab_buttons`): past three tabs the chosen
  one shows its picture and name, the others the picture alone (the first item of the kind,
  `Items.of_category`, drawn once the pictures are ready), a tab with nothing in the bag or the blueprint near
  faded (`EMPTY_TAB_FADE`, `BuildMode.tab_has`); «Building» is named short (`TAB_TITLES`). The farming mode's
  bar shows no tabs: on entering it `filter` = «all» (`WorkMode._start_filter`).
  What the blueprint needs (2026-11-26, the building UX's PR 5): `BuildMode.need` counts the ghost cells (one
  block of their item each, a slope too, digging none) and ghost things (one each) within `Plans.PLAN_REACH`
  of the player (`count_need`, again when the blueprint changes or the player walks `NEED_STEP` cells, at most
  every `CHECK_TIME`, once the blueprint and the bag have stayed `NEED_SETTLE` as they are; `short_of` compares
  the need with the bag's count taken with it, `_have`, so the ghosts do not blink red between the news of a cell
  built and of the bag, 2026-11-26); the palette puts those items first, the most needed first, also the ones the bag has none
  of (dimmed, ×0; a tap says they are not in the bag), with the need in the cell's top left (`HotbarSlot.tag`,
  `tag_color`: always pale as the bag's count, 2026-11-26; a shortage, `short_of`, tints the ghosts red; blocks are never short when building is free)
  and the need and the bag's count in the tip. A block (a fence, a road: `Plans.drawn_with`) counts the chests
  near too (`BuildMode.have`: `game.workshop.stock()`, as the server builds from them, decision 219, 2026-12-19):
  the cell's number, `_have` (looked at each `CHECK_TIME`, since a chest changes without the bag), `short_of`, the
  auto build's `_has_blocks` and the tip; the cell stays dimmed while the bag has none (the hand holds only the bag's:
  a tap says the block is in a chest near, take some to draw).
  Making what the blueprint lacks (backlog 2з item 5, setting «Создавать недостающие блоки» in «Игра → Автоматические действия»,
  `build_make_lacking`, off by default; the user's rework of 2026-12-21: no button on the panel): while the auto build
  runs (`auto`), what the blueprint near lacks (`lacking`: need less have less what the craft queue already makes,
  `Workshop.queued_count`) goes into the craft queue at once (`make_lacking`: `Workshop.lacking_jobs`, a request
  `craft` [id, times, "", PARTS_WITH] each, as «Делать вместе с заготовками», at most every `LACKING_EVERY_MS`), and
  with no blocks left the auto build stays on while the queue makes what the blueprint needs and can work
  (`_waits_for_lacking`, `_making_need`: not paused, its station near). It stops with
  «[nothing_the_blueprint_lacks_can_be_made]» when nothing more can be made.
