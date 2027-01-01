# Sky lanterns

Paper lanterns let go into the sky (`content/tools/sky_lantern`): three shapes, each with a way to fly of its own. Two are made
by hand of 2 paper, a branch and a tallow candle at Crafting 5, all year round; a dye takes the paper (`cloth`).

- **The rules**: `src/shared/game/placed/sky_lanterns.gd` (`SkyLanterns`). `Protocol.SKY_LANTERN` [slot, or -1 for the hand in
  use] → `let_go`: only under the open sky and only empty or with one written note in it (its `storage`, as a bottle for the sea).
  In the hand it goes by a tap (the controls' use `sky_lantern.kind`), in the bag by the button «Let it go». The bag shows the place for a
  note of those with one in it and of one empty lantern of each kind (`InventoryWindow`), not of every one.
- **The way** (`at`) comes of the item (`sky_lantern.height`, `sky_lantern.drift`), the place, a number and the wind of the moment it was let go,
  nothing else, so the server tells it once (`Session.lantern_flew` → `Protocol.LANTERN_FLEW` to those within `SEEN`) and every
  client draws the same flight. The dome (9 units, drift 0.6) goes high and far, the round one (6, 0.45) between, the box
  (3.2, 0.3) low and slow. One burns `BURNS` seconds, the last `DIES` of them fading, then it is gone.
- **Rain and hail** (`falls_wet`; snow does not) put it out: let go in the rain it is wet after `WET_AFTER` seconds and down
  `WET_FALLS` later. A rain that starts while one flies takes it down on the screen (each client sees that by its own clock);
  where one with a note lands stays as it was worked out.
- **One with a note** comes down where the wind took it: `WorldData.sky_post` (saved as `sky_post` of world.json, at most
  `OWN_MOST` a player and `MOST` a world, neither found nor lost ones counted). `SkyLanterns.step` lays it, once its land is made,
  on the dry ground nearest as `sky_lantern.lands_as` for `sky_lantern.lies_days`; it twinkles (`glint`), and opened in the bag
  (`Treasure.open` → `SeaPost`) it gives the note signed by its writer. `sky_post` on that item keeps the sea from taking it
  back as it does a bottle.
- **The picture**: `src/client/view/effects/sky_lantern_view.gd` (`Effects.lanterns`): all in one MultiMesh, at most `MOST`,
  the pictures drawn by code (a shape a row, a lean a column) with the glow in them (`sky_lantern.gdshader`).
- **The light under them** is steady and never leaps from one lantern to another (the user's words on the first two films,
  2026-12-30). The first `LAMPS` (4) that are low have a lamp of their own each, kept till the lantern is higher than `POOL_HIGH`
  or out; the first lamp casts real shadows while the settings draw them and no fire or torch has one (`_cast`), and stands a
  little nearer the viewer while the lantern is by the head, else the body would shade the ground all round. Up to `GLITTER`
  lanterns over water glitter on it as a fire does (`glints`, taken by `WaterEffects._glints` into the places the fires leave),
  each with a place it keeps.
- **When there are more** the others have a pool of light instead of a lamp: the faces of the ground's columns round it drawn
  once more with light added (`lantern_pool.gdshader`), cliffs and water too, at most `POOLS`, the lowest. A lamp that comes free
  goes to one of them, the pool giving way to it softly (`bright`). A pool's mesh is laid anew as its lantern comes over
  another column, one a frame, its columns read some a frame. By day there is no light on the ground.

Tests: `tests/unit/nature/sky_lantern_test.gd`, the request in `security_test.gd`. Benchmark: «24 sky lanterns» of the night's
novelties.
