# The blueprint and tools

Part of [Hands and the world: digging, building, chopping, mowing, gathering](../interaction.md). The blueprint (plans) and what a tool can do.

- The blueprint is a chain of parts (each calls only itself and the parts before it; callers preload
  `plans.gd`): `plans_shapes.gd` (the limits, the state kept, the shapes drawn: `shape`, `flight`, `erase_box`,
  static) ← `plans_cells.gd` (the ghost cells as kept, the farming mode's marks told apart, `is_mark`; ghost
  blocks put, set and taken off; `cell_of`, `take`) ← `plans_things.gd` (the ghost things) ← `plans_blueprint.gd`
  (`draw`, `replace`, `earthwork`, levelling, `sort`, `near`, `build`) ← `plans_farm.gd` (`mark`, `farm`) ←
  `plans_copy.gd` (the copy of a building: `capture`, `turned`, `paste`) ← `plans.gd` (the save: `to_list`, `from_list`, `take_all`). The text below names the blueprint as a whole.
- `src/shared/game/plans/plans.gd` — the blueprint (decision 163, build mode 2026-11-06): ghost cells with a block
  or a fence link in each (`cells`; a fence is `is_fence`, drawn only by a line and a square of one link in
  height and thickness, `build` puts the link as a thing `Placed.put` facing the player, `_put_fence`; a road,
  `is_road` — paving, a boardwalk, decision 210, the user's picks of 2026-12-16 — is drawn only by a line, a
  plane or a square (`ROADS`) one level high whatever the height, with no form and no earthwork: `road_cells`
  puts each cell of the shape into the ground under it (`WorldActions.lay_spot`), so it follows the slopes,
  blocked over stone, water, ground players built and a road; `build` lays it, `_lay_road`, where the ground takes
  one (`WorldActions.can_lay`), and stands it as any block where it does not: a ready bridge's deck, a hole dug
  under the ghost since; the eraser's
  `road_under` takes a road's ghost a level or two under the box and marks a road laid a level under it
  (`CUT`); `PlanGhost._road` draws its ghost as a blue sheet a hair over the ground) and the
  block's shape, if not a cube (`forms`: slope, steps — `WorldData.forms`; `PlanView` draws them with profile
  lines; a line, a plane or a square drawn with a form is a flight, `flight`: from the first corner one level high to the
  last at the height chosen — a line and a plane along the stroke (a plane all across its width), a square along both sides to the far corner — each column cubes under a slope or a
  step on top where it rises; an upturned slope mirrors it from the top, the first column hanging at the height,
  and its cells are not told as hanging, `sort` `hangs` (`hangs_by_shape`); with `BAND` in the form (32) the
  flight is a band one block thick: a column holds its top down to the level of the one before, the lowest
  cell where it rises the slope turned back (an upturned one under a slope, a slope over an upturned one) or,
  under stairs, a notch (`WorldData.FORM_NOTCH`), so the underside steps as the top does; a band hangs by its
  shape too; a room is of cubes, `FLIGHTS`), the figures `shape` (`KINDS`: «line» — a wall along the main direction of the stroke, «plane» — a
  floor in place of the top ground cell, «square» — walls along a rectangle with no opening, «cube» — floor,
  walls and ceiling, «flatten» — level the ground: natural ground above the level of the first cell (up to
  `FLAT_UP`) becomes a «dig out» ghost (`CUT`), pits under it (up to `FLAT_DOWN`) — a ghost of earth from the
  bag; buildings and trees are not touched; `build` first digs from above with the best tool of the bag
  (`best_tool`, its wear), then fills; height 1–6 (`MAX_HEIGHT`; for a plane — layers upward, for a cube — the
  whole height with floor and ceiling, not less than `MIN_ROOM` = 3), thickness 1–4 — for a line rows from the
  drawer, for a square inward; all figures except levelling are placed on top of the chosen surface; walls —
  `ON_BASE` — begun on a wall built, its ghost or blocks marked `CUT` begin at the wall's foot, `stroke_base`,
  on a floor laid in the ground or a ceiling, `_plate`, on top of it), `sort`
  (which cells of the figure will stand, which are inside blocks or underground — not drawn, cells built of the
  block already are in none, which lower ones
  hang over a void — uneven ground, told and drawn red but still drawn; none for a figure laid on a structure,
  `_on_structure`, as a ceiling over walls, whose middle the walls hold — the user's picks of 2026-11-27, 1А 2А;
  the client shows the same), `earthwork` (with `level`; uneven ground, see «On a slope» below), `draw` (draws or, with
  `erase`, erases the ghost in the whole box of the figure,
  `erase_box`, and the legs under its lowest level, `legs_under`; with `level` the box reaches `FLAT_DOWN` under the figure but takes only the earth's ghost there, `is_earth`;
  in the figure's box the blocks players built with no ghost on them are marked `CUT`, `takes_down` (not natural
  ground, not a thing's cell), and `build` digs them out from the top into the bag, `WorldActions.dig` `to_bag`
  (2026-11-30: the eraser takes off the blueprint and what is built alike; erased again, the mark goes; the action
  button reads «Разобрать» while such a mark is in reach, `taking_down`; the things set down in the box go into the
  bag at once, `Requests._take_things_in`, but graves and fires, and another player's on land nobody claimed only
  within the hand's reach, `Placed.strangers`, 2026-12-22; the client leaves those out of the red, `Land.strangers`);
  with `replace_it` — `replace`, idea 6 of 2026-11-26: in the box every block players built of another material,
  `replaceable` — not natural, not a tree's, no thing in it, becomes a ghost of the block in the hand keeping its
  form, and ghost blocks of another material there are repainted; `build` swaps such a block in one work, from
  the bottom, only with the new block in the bag and a tool for the old one, `best_tool` and its wear, the old
  block into the bag as dug, so no hole is left; soft built ground is taken in place as a floor's), `clear` (erases the ghost nearby), `build` (`_pick_ready` sorts the cells, `_build_cell` builds one; one cell: the
  lowest, then on a level one after another, 2026-11-26: the end of a row first, the fewest ghost cells beside it,
  then the nearest the cell this builder built last, `_last_built`, else the builder; on any level — the view's slice does not stop one building a ceiling from
  inside a house; a block (a fence, a road) from the bag, then from the chests near that the builder may open
  (`stock_of`: a `Stock` as crafting's, within `Stock.REACH`, decision 219, 2026-12-19) — first the one in the hand; it goes where something solid
  touches its cell by a face or along an edge (`WorldActions.can_put` with `by_edge`: each ring of a hipped roof meets the ring
  under it along an edge alone, and so do eaves the wall's top; by hand, `place_at`, only a face counts); a floor replaces soft earth and gives it
  to the bag; with no blocks — waits), `to_list` / `from_list` (saved with the world, `"plans"`; JSON keeps a cell as `"(x, y, z)"` and a form as a
  float, `cell_of` reads them back), `take` /
  `take_all` (the client's copy, `Protocol.PLANS`, `PLAN_CELLS`; a blueprint read anew, `from_list`, goes whole as `PLANS` from `PlayerLink._on_plan`, since single player's link joins before the save is put in; over a socket a client holds only what lies in its chunks: `in_chunk` tells it with each chunk, `forget_chunk` lets it go, `more_out_of_sight` says that there is more, [server.md](../network/server.md) «The far land»). It is held by the session (`session.plans`),
  the hands' rules ask it through `actions.plans`; `WorldActions` is passed to `draw` / `build` as a
  parameter, with no reference cycle. `turn_form` turns the ghost of a lone slope or stairs a quarter: the
  whole column of ghost cells with forms over and under the cell (`column_of`, `formed_at`), within
  `PLAN_REACH` and by the right «build». Requests: `PLAN` [kind, from, to, height, thickness, erase, form, level, replace (both may be left out)],
  `PLAN_TURN` [cell], `PLAN_CLEAR`, `BUILD` (the action button of build mode, whatever is in the hand).
  Ghost things (the user's picks of 2026-11-26, 1А, 2А): doors, windows, hatches, furniture and stations, the
  campfire too (user 2026-11-27; a ghost is no station: it lets nothing be made, warms and burns nothing), drawn into the
  blueprint, `things` — records `{item, cell (north-west), turn, cells (each cell it fills,
  `Placed.volume_of`), key (the first of them: its name, as a set down thing's), wall (an opening's: the ghost blocks it took the place of, offset → block)}`, at most
  `MAX_THINGS`, indexed by cell (`thing_at`), told by the signal `thing_changed`; `put_thing` sets one of a
  thing in the bag where it would be set down (`Placed.ghost_spot`: as `put_spot`, but ghost blocks hold and
  back it as built ones do, other ghost things' cells are taken, an opening may stand in ghost blocks and takes
  them off into its `wall`); `move_thing` moves it the same way (`Placed.ghost_move_spot`; an opening along its
  wall, its own cell and turn + 2 turns it the other way round, `Placed.flip_spot`), `erase_thing` takes it
  off (its ghost wall back), and erasing by a box and `clear` take ghost things too; `build` sets them only
  when no block nearby can be built (`near_things`: the lowest, then the nearest; `_build_thing`,
  `Placed.put_ghost` — at its very cell and turn, from the bag at that moment; a door
  set into a ghost wall remembers the wall's blocks as its `cut`); a thing set down for real takes the ghost
  things off its cells (`drop_things_in`). Saved in `to_list` as dictionaries (`thing_record`, `_read_thing`;
  an older loader skips them), told to the copies by `GHOST_THING` / `GHOST_THING_GONE`. Requests
  `PLAN_THING` [item, aim, view turn, kept, face], `PLAN_THING_MOVE` [cell, to, turn, face], `PLAN_THING_TAKE`
  [cell].
  A roof (backlog 2з item 6, decision 219): the shape «roof» (`KINDS`) over the rectangle drawn on the level of its
  first cell (on the walls' top or a ceiling), `roof` → cell → form: of ramps rising a level a cell, the kind in
  bits 0..1 of the stroke's form (`ROOF_SHED`, `ROOF_GABLE`, `ROOF_HIP`) and the side the slopes rise toward in bits
  2..3. A shed rises across toward that side, its high edge walled down with cubes; a gable rises from both edges of
  that axis to a ridge (two ramps meeting, cubes where the width is odd); both wall their gable ends in under the
  slopes. A hipped roof rises from all four edges, its corners `WorldData.FORM_HIP`, its flat ridge cubes flush with the tops of the ramps beside them. At most
  `MAX_FLAT` columns and `MAX_SHAPE` cells (`too_big` counts it made, with the form); `draw` lays it with no
  earthwork and nothing told hanging (it rests on the walls); a form 0 (the eraser's box) is the tallest, a shed
  along the longer side.
  The copy of a building (backlog 2з item 7, decision 219; `plans_copy.gd`, the sixth part, between `plans_farm` and
  `plans`): `capture` takes off a box of columns (from the level under the surface tapped up `COPY_UP`) the blocks
  players built (not the generator's ground, water, a tree, a road in the ground, the soil of a filled dip) and over
  them the ghost blocks, with their forms, the fences, and the things and ghost things whose cells all lie in it (a
  light as a ghost light, a door standing open by the cells it fills shut; not a grave, a fire but a hearth, nor a thing no one
  sets down, `prop` none: a drum lying in the demo world), as plain data off its lowest corner (`size`; `sunk` when its
  lowest level lay in the ground, most of the cells along that level's edge beside the generator's: laid a level lower,
  in place of the top ground cell); at most `COPY_BLOCKS` blocks, `COPY_SIDE` columns across and `COPY_HIGH` levels high, else `{"big"}`. `turned` turns it a quarter at a
  time (offsets, a form's side, a hip's two, a thing's turn and its north-west cell by `Placed.cells_of`), `mirrored`
  lays it east for west (a thing whose own cells differ from both sides, a coop with its ladder at one end, keeps its own);
  `copy_to_plain` / `copy_from_plain` keep it in the player's save. `PLAN_COPY` [cell, items, blocks as five numbers
  each, things, level, sunk] (`pack`) is read by `read_copy` (every item a block the blueprint draws with, not a road,
  or a thing set down or a light hung as it may hang; offsets within `COPY_SIDE` × `COPY_HIGH`, forms a world's, counts
  bounded; whatever `capture` takes it reads back, `plans_test` `_test_copy_reads_back`). A thing is checked by where its
  own cells begin (`_probe_low`), not by its north-west cell: one wider than deep (a double window or door, a bench, a
  painting) fills the east or the south side of its square in turns 1 and 2, so at the west or the north edge of a copy
  its north-west cell lies outside the copy, at -1 to -3. Then
  `paste` lays it with its lowest corner at the cell: each block where one could go (`fits`, its `sunk` lowest levels in
  place of soft ground, as a floor), with `level` the ground under its rectangle levelled (`_level_copy`: dug out and
  filled with soil, `_level_columns` with no legs, but into the ground only under the copy's own cells, so the lawn round a
  tower's legs and under eaves stays; a bump reaching over the copy goes whole when it is at most `FLAT_UP` levels high, a
  higher hill stays over it, `_cut_to`), then each
  thing where its cells are clear or to be dug out, as a room in the ground (`_set_copied`: an opening takes ghost
  blocks into its wall); within `PLAN_REACH`, `MAX_CELLS`, `MAX_THINGS`; one step of undo (`Requests.RECORDED`). The client takes and keeps the copy; the server
  trusts only what `read_copy` lets through, and a blueprint is only an intention, built by the rules as any ghost.
  The ready blueprints (decision 231; `plans_ready.gd`, the seventh part, between `plans_copy` and `plans`; records
  `blueprints` read by `src/shared/content/blueprints.gd`, written by `tools/art/blueprints/make_blueprints.py`, the big
  ones taken from the demo world by `demo_export.gd` beside it, its stairs a part `steps` of their own, so a swap of the
  walls leaves them alone): `Blueprints.cells` turns a record's letter layers into
  cells off the lowest corner, its stretched middle laid `repeats` times (0..`MOST_REPEATS`; each repeat `rise` higher
  on the near side, stairs), `swaps` (part → block of its `swap` list) taken, its furniture (`extras`) only when asked;
  `ready_copy` makes it a copy (`capture`'s shape, its lamps and lanterns as ghost lights: a thing's 5th field `hang`,
  `Placed.HANG_*`, turned and mirrored with it; a record's layer `ground` is the ground's top, so it sinks `ground + 1`) with its «down» blocks listed
  (`down`: offset, item, the levels free under it), which `turned` / `mirrored` carry and `founded` runs down through air
  and water to the ground (`piles`, `DOWN_MOST`) where it is laid; a copy that needs no piles comes back the same
  dictionary. `unfit` tells the build mode the cells a copy cannot go on as `paste` would find them (`plans_test`
  `_test_held_copy`): it is asked at each cell the finger goes to, and a big blueprint has a thousand blocks, so the
  land (`Territory.any_claimed`) and the reach are asked of the whole first, and a cell in the open air is told by its
  column's mask.
  `PLAN_BLUEPRINT` [cell, id, turns, mirrored, repeats, swaps, furniture, level] names only the record: `lay_ready`
  builds it from the server's own content, refuses one not loaded (`Blueprints.possible`), a swap its list lacks or a
  player whose building skill is under its `level` (`[this_blueprint_is_not_open_yet]`), mirrors then turns it as the
  build mode shows it and lays it by `paste`, the ground levelled when asked or when it goes into the ground, never
  over water (a bridge's river is not filled). A blueprint must be laid whole, built to its last block and thing and
  walked up: `plans_test` `_test_ready_built` builds each of them furnished, turned and mirrored one way or another, the
  water's over a stream, opens its doors and sends a body up every flight of its steps (`_unclimbed` of `test_case.gd`,
  the demo world's stairs too, `generation_test`). A body is 0.94 wide and 1.8 high, so nothing hangs over a flight one
  cell wide (a picture stopped it), and the cell before a door is flat (from a step the head is in the lintel). All a
  blueprint asks for must be made or found (the content graph's check `unbuildable`).
  A room with a door (backlog 2з item 3, the build mode's setting «Дверь в комнате», `build_room_door`, off by
  default): a «cube» stroke sent with the 11th `PLAN` flag `door` gets, in the same request (one undo step),
  `room_door`: the smallest door of the bag (`door`, not a hatch or a fence) the walls are high and long enough
  for, set as `put_thing` would in the middle of the wall on the player's side (the side they stand past most;
  from inside the nearest), its face outward. Nothing leaves the bag; no door, no ghost door.
  Undo and redo (`plan_history.gd`, the user's picks of 2026-11-26, 1А 2А): each player's request that changes
  the blueprint (`Requests.RECORDED`: `PLAN` drawing or erasing, `PLAN_TURN`, `PLAN_CLEAR`, `PLAN_THING`,
  `PLAN_THING_MOVE`, `PLAN_THING_TAKE`) is one step of their own history (`Requests.history`, `begin` / `end`
  round the request: the cells it touched, from the `changed` signal, with their item and form before and after,
  and the ghost things that went and came, from `thing_changed`), `PlanHistory.MAX` 50 steps, a new step drops the
  steps undone; building, farm marks and things set down at once are not in it. `PLAN_UNDO` / `PLAN_REDO` []
  put a cell back only where it is still as the step left it (a ghost built or changed by someone else meanwhile
  stays; no ghost goes on a block built meanwhile, `_fits`), only within `PLAN_REACH` and where the player may
  build; a step with nothing within reach stays, with a line to the player (answer -1). The link tells the
  client the counts (`PLAN_HISTORY` [undo, redo], `BuildMode.take_history`) to dim the bar's ↶ ↷. Kept while
  the player is in the world (a reload keeps it), not saved.
  The same holds the farm mode's marking: the values of `cells` that are `is_mark` (every mark begins with `~`:
  `TILL`, `WATER`, `REAP`, or `SOW` and the id of what is sown and planted, `sown`; a save from before 2026-12 kept
  the seed id alone, `from_list` reads it as a mark to sow, audit GAME-8) lie on the top ground cell (`surface` looks for it in the column ±
  `FARM_UP` / `FARM_DOWN` from the level of the touch); `farm_columns` — a line along the main direction or a
  whole rectangle (`MAX_LINE`, `MAX_FLAT`), `mark_fits` / `farm_sort` — where the work is possible, `mark`
  (draws, replaces other marking, with `erase` erases it in the columns), `farm` — the mode's action button:
  the work of one mark nearby with a tool from the bag (the best hoe, a can with water, a sickle or hands — by
  `area`), on as many marked cells around as the tool takes; a «sow» mark on grass is dug first when the bag holds a hoe, else sown wild; done and
  impossible marks go, waiting ones (green crop, winter, no tool or seeds) stay, and the answer `{"idle"}`
  with a reason releases the button. The blueprint (`near`, `build`, `clear`, erasing by a box) does not
  touch the marking, and vice versa. Requests: `FARM` [work, from, to, square, erase], `FARM_WORK` (in
  `PACED`), `FARM_CLEAR`.
- On a slope (`Plans.earthwork`; the setting «Ground under a figure» = «cut and legs», `build_level` 0, the default; the
  user's item 11 of 2026-11-26 and picks of 2026-12-22, decision 238) a figure of blocks is fitted to uneven ground:
  - Into a slope the ground is cut: under its footprint (a line's columns, the whole rectangle of a plane, a square or a
    cube) the natural ground from its lowest level up is a `CUT` ghost, whole, to the open sky, where it stands at most
    `FLAT_UP` levels over the figure's level, only to the figure's top under a higher hill (`_cut_to`) and for a line,
    which cuts only its own cells. The figure's own cells in the ground stay its blocks, and `build` digs them first
    when no block takes their place at once (`_buried`, stone).
  - Out from a slope it stands on legs of its own block down to the ground, through water too, at most `DOWN_MOST`
    levels (a deeper drop is left and the figure hangs there). `_footing` names their columns: all of a wall's (a line, a
    square), the rim of a room and of a flight across a rectangle, posts under the edges of a floor (at its corners and
    at most `POST_STEP` cells apart), whose rim between them closes only a gap one level high. None where the figure's
    cell is built already or, walls apart, joins a structure beside it (`_joined`), nor under a figure laid on a
    structure (`_on_structure`: under it a block players built or a ghost block, not of loose ground, that does not stand
    on the ground: a ceiling over walls, an upper floor, a roof; a paved path or a floor on the ground, or a dip filled
    before, is none), whose room stays open.
  - A leg is a ghost cell with the bit `LEG` in its `forms`: `form_at` reads the form without it (what is drawn and
    built), `form_kept` keeps it in a save and at the clients; the eraser and a replacing stroke take the legs with the
    lowest level of their figure (`legs_under`, `with_legs`).
  - A figure of loose ground (`Mat.can_slope`: earth, sand) lies on a heap of soil instead, at most `FLAT_DOWN` levels
    high, as a copy does (`_level_copy`); a flight of slopes or stairs has only its legs, under the columns that reach
    down to its level (a band's underside and an upturned slope stay open), and the hill it goes up stays; a fence takes
    the ground as it lies.
  - `sort` takes the earthwork: the cells in the ground fit, those over legs or soil do not hang, and no leg stands under
    a cell that does not go on.
- Ghost lights (2026-12-22): a light in a copy or a ready blueprint is a ghost thing with `hang` (0 standing, 1..4 on
  the wall N/E/S/W, 5 under the ceiling); it fills only its own cell, is never moved by `move_thing`, and is built
  (`_build_light`) only where `Placed.light_put_spot` puts it on that very cell with that hang, so a lantern waits for
  the wall or post it hangs on. The light tab itself still sets lights at once, not as ghosts.
- `src/client/game/bed_marks.gd` (`BedMarks`, owned by `Props`) — while the farm mode is on, a blue drop hangs
  over each crop near the player (`REACH` cells, at most `MOST`) that grows dry and a golden sparkle over each
  ripe one (a giant's once, on its root bed), so the garden shows where to water and where to reap (queue 2и
  item 7). A bed is dry by its material (`Mat.BED`: the server sends the cell, not the record, when a bed is
  watered or dries); a wild crop by its record's `wet_until`, sent again (`looks_changed`) when it is watered
  (`ActionsFarm.wet`) or rain or a ditch wets it. Drawn by `src/client/game/pixel_marks.gd` (`PixelMarks`, the yard's marks
  over the animals too): one MultiMesh of the particle shader, its `shape` the pictures side by side,
  `NEAR` units nearer the camera than the crop, as many pixels over the bed at any tilt of the camera; test
  `farming_test.gd` `_test_bed_marks`, `over_heads_test.gd`, shot `ground-farm-marks`.
- `src/shared/content/tools.gd` — what a tool can do: a material says what digs it (`dig`), how hard it is
  (`hardness`: a gate — a pickaxe or axe needs strength not less) and how tough (`toughness`, with no field —
  as the hardness: a blow of a tool weaker than it lasts strength/toughness times longer, `swing_time`), an
  item says what tool it is (`tool`, an open class: the engine knows the work in the world for `WORLD_KINDS`,
  any other class there is hands and does not wear), strength (how much durability a blow takes: a tree falls
  when the blows have reached its `hits`, `hits_to` — how many), how many cells per swing (`area`), the swing
  time and reach; `ROLE_OF` / `role_of` — the skill each class of tool leads (one map for the rules and the
  character window); the model — `docs/balance/GAME_BALANCE_DESIGN.md`; bare hands are a tool with no item
  (`Tools.HAND`), their strength, swing, reach, which grass they cut and how many times slower they dig ground
  are the fields `hand_*` of the world's start (`content/core/data/starts.yaml`, a bundle's patch can change
  them); what is got with what — the functions `can_dig`, `can_chop` (an axe fells a tree and a bush),
  `can_dig_out` (a shovel digs a bush out), `can_knock` (a sword and a scythe knock berries down), `can_gather`
  (hands gather from trees and bushes), `mows`: both the hands' rules and the content graph ask them, so the
  check and the game do not diverge; the order of cells (around the touch, in front of the body outward, under
  the feet last), the brush shapes for blocks.
