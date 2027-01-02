# The body and the players on screen

Part of [The character: bag, strengths, skills, body, death, sprite](../character.md). The body on the grid, the server's and the client's character, the player and other players on screen.

- The body is a chain of parts (each calls only itself and the parts before it; callers preload `body.gd`):
  `body_base.gd` (the limits, the state kept, the cells round the feet, water, bog, ice, `knock`, `parting`) ←
  `body_trunks.gd` (trunks standing, logs and stumps lying, posts, `solid_near`) ← `body_collide.gd` (`_collides`,
  the ground's top, `_try_move`, ladders and climbing) ← `body_sail.gd` (a vessel afloat: hull, sail, oars) ←
  `body.gd` (`step`, `_step_cells`, `speed_at`, the weather's pace). The text below names the body as a whole.
- `src/shared/game/player/body.gd` — the body on the grid: `step(at, delta, jump)` (a longer `delta` is walked in
  steps of `STEP_MOST` 0.05 s, so a fall never passes through a floor), walls and blocks (a step is tried along x, then z; one stopped
  by a wall with the body's middle within `ASSIST` of its column's middle lines it up with a gap of one cell, `_line_up`,
  but not back against the way it goes across when that is at least `CROSS_KEEP` of the way ahead, so walking on a slant
  into a block's corner slides round it, not stands at it; `_test_corner_slide`; a step a wall stops goes on up to the wall, `_up_to`, not left up to a step short of it, which under a narrow cave shaft's roof made a jump onto the ledge beside bump the head; a body caught in the ground gets out up onto it, a hair aside within half a cell or into the middle of its column, `_free_spot`; `_test_shaft`; up to a cell, in its own column up to two, `_up_onto`: a steep slope's block becomes a whole cube once the ones beside it are dug, and the body digging round itself was left standing in it, 2026-12-23, `actions_test._test_dig_on_a_shore`; one put on a bed or a seat with no room over it to stand, in a room two cells high, gets off it once pushed, onto the floor the way of the push or on another side, never through a wall, `_off_bed`, `_test_off_bed`; asleep it stays, `Player._take_claim`), slopes (the pace is along the ground: the run is shortened by the rise, `SLOPE_MOST`; on a ramp or a curved
  slope the body stands at the slope's height under its feet, `FEET` round its middle, not at its highest point under
  the whole body, and with the feet on a slope the ground round counts lower by how far it is from them, `_soft`,
  `_off_feet`, so it walks onto a ridge or a hill's flat top smoothly; 2026-11-30, it hung over a roof; three times as fast
  on a shore's slope going on down a level under the water, `_steep`, `STEEP_EASE`, where it stuck walking out of the water
  or along its edge, 2026-12-15) and steps, water and
  swimming (`_water_cell`, `_water_surface`: the water of the feet's cell; on a slope the feet are in the ground's own cell,
  and `WorldData.water_over` tells what water stands over it: that of its own column or, over a shore's slope, the water
  beside, as `WaterMesher.shore` and `deep_shore` draw it on; `_test_water_over_feet` holds the two together. Down a
  sloping bed the body wades till the water is `STAND_DEPTH` deep, at its chin, and swims from there with the feet
  `SWIM_DEPTH` under the surface; in water it walks up ground no higher than `STEP_UP` as on land, without the hop it
  climbs out with, `_pull_up`; with only its `ANKLES` in it, it goes as on dry land: no climbing out, no current. Taken for
  dry on a slope, the body walked on along the bottom with the water over its head, 2026-12-25, `_test_sloping_bed`),
  the bark of a trunk thicker than its cell in the cells beside and across its corners
  (`WorldData._bark_touched`, an octagon as drawn), the wood of the trees drawn in 3D (its cells stop nothing and are
  not stood on, `WorldData.drawn_wood`): the trunk of a standing tree of a species with looks, the stump it leaves and
  a broken trunk standing in the woods hold the middle of the feet `TreeLooks.FEET` pixels off their bark as it is
  drawn (`_trunk_touched`: the look's rings, look.yaml `ring`, fitted to the first tube of its wood by
  `tools/tree_fit.gd`: circles round its axis by height, the same whichever way the camera looks, turned as the tree
  stands and grown its own height, `trunk_of`, `Growth.rings_at`, `own_scale`; a broken trunk not grown), from the foot up to the
  trunk's cells of log or a stump's cut (`top`, grown with it), the deeper of the rings at the feet and at the head
  where a step began (`TreeLooks.ring_at`), so a body falls past a leaning or narrowing trunk, not onto it
  (`_off_cone`); a stump's cut and a broken trunk's top are stood on: a body coming down from above lands on it, one
  lower than a step is walked up onto (`_trunk_top` in `_ground_top`), and its figure is drawn a hair nearer
  (`on_trunk`, `Player.place_sprite`, sprite.gdshader `depth_lift`); one inside (a tree grown round it) walks out, the
  server's `blocked(claim, from)` lets it; a step into a ring slides round it (`_round_trunk`, `_off_ring`), so
  passing a trunk never catches; `_find_trunks` gathers the trunks round the body's cell from `WorldData.tree_chunks`
  once it comes into another cell or `TRUNKS_FRESH` steps after, a step keeps those within `TRUNK_STEP` of where it
  began, and each is passed over by its `hold` circle before its rings are asked (`WorldData.trunk_look`,
  `trunk_hold`); a log or a fallen trunk lying in the woods holds the feet `FEET` off its bark along the line it lies
  along as drawn (`_piece_touched`, look.yaml `axis`, turned as the tree would stand: each stretch ends flat as its cut
  is drawn) where the body's height meets the bark there: it is walked round (the user's pick 2Б), the limbs of a
  fallen crown walked through, and a body coming down on it stands on its bark's top (`_lying_top` in `_ground_top`,
  `on_trunk`), a plant that is `solid` (a cactus: a post `SOLID_HALF` cells
  round its root where Foliage draws it and `SOLID_HIGH` levels high, not jumped over; `Grass.solid_plant` finds
  it; `_find_posts` gathers those within `POST_REACH` columns once the body has gone a cell or `POSTS_FRESH`
  steps, so `_collides` asks only of them; one the body stands in already (`_in_plant`) lets it walk out), a leaning ladder or a rope hanging from a hook (`_climb`, «Ladders» below), ice (it glides: speed comes and goes by `ICE_GRIP`; skates worn on the feet, the item's `skate`, make it `skate` times faster, a push gathering speed `SKATE_PUSH` times as fast and a coast losing it `SKATE_COAST` times as fast; faster than `SKATE_CARVE_FROM` a push swings the glide round along an arc that keeps its speed, no more than `SKATE_CARVE` sideways (`Body._carve`: the faster, the wider), a push back brakes it, and the figure faces the glide (`Player.animate`); a jump on skates flies on at the glide it left the ground with, while on the ground they leave `skate_land` of the pace: `Body.skate_pace`, also in `speed_at`, so the server's check of a claim follows; set by `Character.update`), deep snow (snowshoes worn on the feet take `snow_grip` of its slowing off, the item's `snow_walk`, set by `Character.update`), shallow water and a bog (rubber boots take `wade_grip` of `WADE`'s and `MIRE`'s slowing off, the item's `wade_walk`; `Character.fit_worn` sets it, on the client too, so the server's check of a claim follows), a swimming vest (`buoys`: `floats_up`, the body lies `BUOYED` higher in the water) and wind (`weather_pace`,
  `air_drift`), a whirl of wind it stands in (`whirl_drift`: round and along with it, none in water, on a vessel, under a roof or over a drop; the whirls near are looked up every `WHIRLS_EVERY` s), the ground's pace on dry ground (`ground_pace`: the material's `pace`, a trodden path is quicker), pushes (`knock`), trails; on a raft or in a boat (`vessel` — the share of a walking step,
  `Character.vessel_pace`: the oars come with the vessel) the body keeps on the water's surface
  (`DECK` under it), goes only on water where its whole hull fits (`hull`: half the width, half the length along
  `heading` and the bow's narrowing, the item's `hull` via `Character.hull`, `HULL` round for none or the back
  seat; looked at in points `HULL_STEP` apart, `_hull_points`; `floats`, `_sail`), so neither the bow nor the side
  ever cuts into a bank; a turn that would swing the hull into the bank pushes it off by up to `PIVOT_PUSH`
  (`_pivot`) or is not made; `hull_reach` — how far it reaches along a way (stepping ashore, a leap off), faster with the
  swimming skill, an overload of the rower's bag slows half as strongly as a step (`LOAD_AFLOAT`); movement
  with inertia (`_row`): the vessel looks along `heading` (set by boarding, `ActionsBoat._set_off`, on the
  client `main._set_off`), turns to the stick no faster than `SAIL_TURN`, speeds up in `SAIL_SPEED_UP` s,
  without rowing it rolls and loses `SAIL_DRAG` of its speed per second, the keel damps sideways drift
  (`SAIL_KEEL`); wind drifts the vessel by its `windage` (`SAIL_WIND`, a light one — `SAIL_BREEZE` of that); a
  hull that hit the shore faster than `SAIL_BUMP` bounces (`SAIL_BOUNCE`), `bump` — at what speed (the knock
  in `steps.gd`); `afloat` — whether it holds; `flow` — a river's current (`Currents`, `Character.flow`)
  carries the vessel and the body in water by the share `SWIM_DEPTH` of itself that is in it. With `noclip` (the
  playtest switch «Noclip», `Cheats`; the benchmark's walks) a body on foot goes through everything at
  `SPEED × speed_scale` (`_ghost`): no collisions, water, weather or shoves; it stands on the highest ground or
  water's surface under its head in its middle column (`_ghost_floor`), never falls (`Character._fall`)
  and stops at a chunk not made yet (`_ghost_made`); `blocked` says no, so the server takes its claims. Where the body
  stands is held by the owner: on the client the player's node passes its place into `body.step` every frame.
- Ladders (`_climb`; the cells of a rope hanging from a hook, `Ropes`, are ladders too; down a long rope, `WorldData.slides`, the body goes `SLIDE` times as fast): the body whose middle is in the
  cell of a link of `WorldData.ladders`, or above the top link by less than `CLIMB_OVER`, does not fall. The joystick
  towards the ladder is up and away from it down, at `CLIMB_SPEED`, also aslant, up to `CLIMB_SLANT` times as much
  across the ladder as along (about 50 degrees); climbing, the body is drawn to the middle of the ladder's cell, or its
  head, half of it still before the cell, stops against the edge of a hatch's one-cell hole or the lintel of a door the
  ladder stands behind (2026-12-22). More across is sideways, off the ladder. Above the top link the joystick towards
  the ladder or sideways takes it out onto the floor there (`_floor_beside`: up only till a step reaches it, with no
  hop; a ladder's top level with the floor is walked over); away from the ladder too, if it came up by this ladder
  (`_risen`, till it climbs down or leaves the column) and there is a floor on that side: upstairs a wall may stand
  behind the ladder. Else away is down, also from the floor a hatch lies in (`FLOOR_OVER` over the top link,
  `_goes_down`): a body as wide as the hole would walk over it. At the foot on the
  ground «away» walks off, a jump lets go for `LET_GO`. The server's body climbs by the height the client sent (`climb`,
  `Player._take_claim`). Tests: `fences_test` (`_test_ladder*`), every ready blueprint's ladders in `plans_test`
  (`_ladders_barred` of `test_case.gd`), `security_test` `_test_ladder_claims`.
- Snowdrifts are ground (2026-12-04, the user's pick Б): while the snow shows them (`drift_size` =
  `Drifts.size_for(clock.snow)`, as the terrain shader's `drift_size`) the body stands and walks on them, `_drift` in
  `_collides` and `_ground_top`: a drift holds the feet from its foot up to its top, so a body walks up over a mound
  (a step up of a little each frame) and lands on it, and one above it or in a cave under it is not in it.
  `src/shared/world/drifts.gd` places the drifts (moved from the client, which draws the same mounds snapped to the
  pixel grid) and keeps in `WorldData.drift_state` the mounds of the chunks near a body and a grid of their tops
  (`SAMPLES` 2 a cell; a sample keeps a mound's foot, its height at full size and its share of the way to the rim, so
  `top_at` shrinks it as the shader does: height × size, none past the share `size` of its base). The body's step
  calls `Drifts.prepare`, which makes one piece a `PREPARE_GAP` (a band of a chunk's mounds or a band of
  `GRID_BANDS` of a grid, nearest first: the 3 by 3 grids round the body, each from the mounds of the 3 by 3 round it; a chunk's mounds only with
  the chunks round it made and final, so the server and the client place the same). An edit marks the mounds within
  `WorldData.DRIFT_REACH` stale (`_drifts_stale`), the old ones serving until the new ones are made, seconds for a body at rest,
  but not over a block dug from under them (`top_at` asks the world: the body hung over the hole); a forgotten
  chunk takes its own along; at most `GRIDS_MOST` grids are kept. The bands of a chunk's mounds are built once
  for the bodies and the drawing (`shared_band`: the client's `Drifts.build_band` of a whole chunk takes them from
  the world). Measure (PC, 2026-12-04): a band of mounds up to 1.3 ms (what the drawing paid before), a band of a
  grid up to 0.45 ms, a step of the body no dearer within the noise (`body_test._test_drifts`).
- `src/server/player.gd` (inherits the shared one) — a player's character on the server, the one over whom
  the rules go: the body and hands are as the client sent them by the event `input`; over a socket the sent
  place is checked by the server's body (3А, [network.md](../network.md)).
- `src/client/game/character.gd` (inherits the shared one) — the character's copy on the client: the bag,
  strengths, death from the server's events (`take`, `take_vitals`), the player's place, the hands (from
  `controls`), the lines under the clock, the death screen, `go_to_column` («Testing»); it runs no rules.
- `src/client/view/figures/player.gd` — the player on screen: moves the body (standing still on the ground with nothing pushing it, a whole step at most
  every `REST_MS` 200 ms: each step asks the ground round it again, several ms a frame on a phone), draws the sprite by the body's state;
  `player.work` begins a stroke (`work_n` counts them, `work_at` — where it is turned: the server tells the
  other players about them), `player.throw` the swing of a thing thrown out of the bag ([figure.md](figure.md)).
- `src/client/view/figures/others.gd` — other players on screen (С3.3): a figure `player.gd` for each of the server's
  snapshots `people` (drawn `DELAY` 0.1 s behind them, between the two nearest), the hands through
  `game.hands.look`, strokes by count (a `throw`: `Props.cast`, their bottle in the hand and flying to `work_at`), the name above the head in the interface's ordinary font (a Label in
  the HUD layer, set every frame at the screen's point above the head, `View.screen_of`, without smoothing)
  and above it a balloon with its chat line (6 s): light, with dark letters and a tail towards the name, so as
  not to confuse it with notices and signs (one's own line hangs so over one's own head, its tail to the head,
  `_own`); `person_gone` removes it. A figure comes into sight and goes out of it in `SHOW_TIME` 0.5 s, left out dot by
  dot (`Player.unseen`, the sprite's `fade`); one going out walks on meanwhile (`_leaving`). In the dark the server tells
  of others only as near as the eye makes them out, and of a mere shape with no name (`Sight`,
  [network/server.md](../network/server.md) «Strangers in the dark»): no name hangs over it, and a tap finds nobody there;
  when its name comes (`known_as`: the figure told under a made-up number goes on under the player's own) it fades in over
  `NAME_TIME` 0.25 s. The name, the balloon and the marks over the head (`Player.marks_off`: notes, the letters of sleep, a
  gesture's icon, a thought, `away`) are hidden too while something drawn stands between the eye and the player, a roof, a wall or
  the ground (`_hidden`: `ChunkStreamer.covered` for the head and both sides of the chest, so a post or a trunk does not
  count; looked at every `LOOK_EVERY` 0.2 s, only for those on the screen, and two looks in a row must agree), for they were
  a way to find people through walls; the leaves of a crown hide them only from `LEAVES_NEAR` 10 cells on. A member of the
  player's own team keeps the name through everything. Players do not walk through each other: each game moves its own body out
  of the others on foot where it draws them (`parting` → `Body.parting` into the body's `nudge`, from `main.gd`
  before the step): by `PART_RATE` 20 of the overlap a second, at most `PART_MOST` 10 cells a second, round
  `PERSON_RADIUS` 0.4 cells each; one walking into another standing is held off, the other's game sees the
  overlap and steps aside, so walking on shoves them at about half the pace (`body_test` `_test_people`). The
  server only checks the places as for walking. It does not step with a body, the
  silhouette behind walls — only one's own (`Player.silhouette`, off for every other figure). The light in another's hand (an item with `light` in their hands
  from the snapshot) burns as a flame in the place of the sprite's flame (`Effects.torch_flame`), and the
  `OTHER_LIGHTS` (3) nearest to the player also shine like one's own torch (`Sky.lamp_gain`,
  `Effects.torch_off`, two torches farther, for a swimming one shorter), with shadows as one's own torch's
  (drawn from «Shadow quality» low, real from high of all but the other players, whose figures stand on
  `PixelView.LAYER_OTHERS`; `Effects.other_torches`) and always as new (how much is left to burn the server does
  not say); `server_test` checks, the shot `team-torches`.
  In deep snow they tread the client's copy of the world (`WorldData.tread`), so their trail eases one's own walking as
  on the server; `server_test` checks.
- What feet leave on the ground, one's own and the others': `src/client/world/footfalls.gd` (`Footfalls`, one for each
  walker, told every frame where the feet are and whether on the ground: `MainFrame._leave_footprints`,
  `Others._leave_prints`). A boot's print every `STRIDE` (0.55), left and right in turn; a jump (the feet rise by `RISE`)
  a mark where it began and one where it came down, a drop of `DROP` cells or more one foot's print, of `FALL` or more
  both feet's (`Tracks.land`; how it looks: [foliage-trees.md](../chunks/foliage-trees.md)). Nothing swimming, wading, in a
  vessel (`rest`) and over a move of more than `LEAP` (2 units at once: a teleport, a respawn). Another player's place
  comes some twenty times a second, so hopping on they may never be told on the ground: a rise out of a fall counts as a
  landing. The same feet part the fog on the ground every `FOG_STEP` along their way, but in a jump, and blow it aside
  where they come down (`FogWays`, [camera-effects.md](../rendering/camera-effects.md)). `footfalls_test`, `fog_ways_test`,
  `server_test` check.
  Skates on ice leave lines instead of prints (`Tracks.skate` → `Tracks.scratch`: a texel
  wide, bluer than the ice, on the clock of prints on ice): pushing, one blade a stride running out to its side; coasting,
  two side by side; out of a jump the blades cut in for `CUT` each way. The figure of another on skates walks while they
  are told moving (their stick pushed) and glides standing between two pushes (`Others._draw`; their `Body.skate` from
  what they wear on the feet).
- Gestures (decision 183): `src/shared/game/people/gestures.gd` — the list `LIST` (wave, yes, no, point, here, bow,
  clap, sit, whistle: the wheel's words, the animation of `player.yaml`, seconds; «sit» — until movement and with no icon
  over the head, `icon: false`; the whistle — while walking too (`moves`), heard (`sound`), and it calls the player's own
  animals (`calls`, [yard.md](../wildlife/yard.md) «The whistle»)), `BIRD_CALL` (not on the wheel: made by the action button with a bird
  call in the hand and refused without one, `bird_call_of`; the hands at the mouth, animation `blow` of `player.yaml`, while walking
  too; heard with the item's `bird_call_sound`, `sound_of`; it calls a flock down, `lures`,
  [rules.md](../wildlife/rules.md) «The flight of the flocks»), `make` (the
  request `gesture`, the name is checked against the list, "" — stop), `now_of` (a gesture ends by time, on
  movement, in water, in a boat, in sleep). A sneeze (`SNEEZE`, a cold's; not in the list, so never asked for) is made by
  the server (`Gestures.sneeze`, not over another gesture, asleep or swimming), goes on while walking (`moves`: the
  figure walks on, its icon `g_sneeze` shows) and ends by its time; animation `sneeze` of `player.yaml`. A thought (`THINK`,
  not in the list either) is asked for by the game of one walking to a marker as it looks for the way (`MarkerWalk`,
  [build-mode.md](../interaction/build-mode.md)), under the sneeze's rules, and gives way to any other gesture; it is
  nothing of the body's: `Others` hands it to `Player.think`, as the walk does for the player's own figure, and a cloud hangs
  right of the head (`THOUGHT_SHAPE`: two puffs, the cloud, its three dots one by one; the user's pick of 2026-12-23, library
  `cloeverden-builds/character/thought/`), over the name of another player. One round of the dots takes 1.44 s, `THINK.time` is
  less, so a thought told once is seen once; asked again it goes on to the end of a round. It hangs as many pixels over the
  head at any tilt of the camera (`PixelView.height_drawn`) and is dimmed a little at night. The character stores `gesture`, `gesture_until`; the server sends
  the gesture in the `people` record (field 17). A tap on a seat (`Placed.is_seat`, an item with `seat`: the
  stool, chairs, benches) is the request `sit_on` (`Character.sit_on`: the body put on the seat, `Placed.sit_spot`,
  over the middle of the seat in front of a chair's back, on a bench at the place nearest it, at the seat's height
  as its model has it, `Placed.sit_spots` read by `seat_spots` — and the gesture «sit» until it moves, facing the way
  the seat faces, `Placed.front_of`, its back to the seat's back). A seat's boxes are as high as its seat
  (`Placed._seat_boxes`, the user's pick of 2026-11-30: a chair's back is not solid, a seat half a cell high is
  stepped over as a step), so the one sitting stands on their top. A sitting figure is drawn where its feet are, never
  nearer the viewer (what shows in front of it is by depth alone): on the ground where its feet were, on a seat at
  the seat's height; afloat (the feet on the water) it is raised by `Player.sit_high` onto the bench of a boat or
  the deck of a raft (`Boats.bench_high`, the top of the vessel's model at the seat). Other
  furniture that stores nothing does nothing at a tap; it is taken up in the build mode. The figure (`player.gd`, `set_gesture`) plays its animation
  standing, above the head — the icon `UiStyle.icon("g_<name>")` for the first `Gestures.ICON_TIME` 2.5 s
  (for others — above the name), its lower edge where that of a 12 by 12 icon would be; movement or work interrupt it. The gestures' frames are poses
  of `tools/art/player/player_moves_art.gd` (`_gesture`; [figure.md](figure.md)): the wave a hand up by the head, a pixel out and back;
  the nod the head a pixel down; the shake the head turned one way and the other; the point and the beckon a hand out
  beside the body, only the round hand, never an arm; the bow the head down with the eyes shut; the clap the hands together
  and apart. The hand that waves, points or beckons holds nothing meanwhile. The wheel of gestures —
  `src/client/ui/people/gesture_wheel.gd` (a button beside the chat in the top row, the key C, digits 1–8 in the
  wheel, then 9 and 0; the ninth, the whistle, has its own key J, which needs no wheel).
- Dances (decision 414): the wheel's last button «Dance» (`Gestures.DANCE`, no gesture itself) opens a smaller wheel of the four of
  `Gestures.DANCES`: a stomp, a squat dance, a spin, a sway. A dance is a gesture that lasts until the body moves, shows no icon over
  the head and is danced to the melody played nearest within `Music.HEARD` (`Instruments.dance_beat`, counted from the melody's
  start on the server's clock, so every device shows every dancer on the same step; a frame is a half beat, a quick or a slow
  melody's taken between `DANCE_LEAST` and `DANCE_MOST` seconds), at the dance's own pace with none. One dancing feels the cold
  `Character.DANCE_WARMTH` (6) degrees less, never past comfort (`_warm`).

## Diving

The user's picks of 2026-12-27: light water, half a minute of breath, new finds on the bed, fish that flee.

- **The rule** (`Body.dives`, `Body._dive`): a swimmer with water deeper than `UNDER` below (`can_dive`; a swimming vest holds
  one up) goes down at `DIVE_SPEED` to `HOVER` over the bed, follows it, rises along a wall it swims against and climbs out onto
  nothing; where the bed comes up to `UNDER` it dives no more. Under ice there is no way on. Coming up is the usual floating up.
- **Asking** (`Controls.dive`, the user's picks 2027-01-02): a touch screen has two buttons in the water: held, the one over the
  jump (`Hud.dive_button`) takes the body down, the jump up; let go, it hangs at that depth (`Body.sinks` 0), right under the
  surface it floats up. The keys: «dive» (U) goes down; Space held goes up, and down from the surface. With the playtest's jumps
  in the air the jump leaps out of the water from the surface, and Space only goes up; the press that brought the body up does not leap.
- **The server** takes a dive from the place told: `ServerPlayer._take_claim` lets its own body down as far as the claim is
  (`sinks`), at the body's pace. In single player no body is stepped there, so `take_input` sets `water_depth`, which the breath asks.
- **The hands** (`actions_dive.gd`): the action button, or a tap on the bed, takes what lies there (`Grass.on_bed`; the plants
  with `dive`, `docs/systems/world-data.md`) or strikes a fish with a leister, however deep the water. Nothing is drunk or dug.
  A diver may stalk fish by going slowly (`CharacterBase.quiet`). A tap on a chest under water opens it
  (sunken boats, [../camps.md](../camps.md)).
- **The figure** (`Player.place_sprite`, `dived`): no new drawings: the swim's frames, all of them under the water's line,
  turned by quarters so a diver goes head first (`_prone`, `roll_card` of `common.gdshaderinc`). A flame in hand gives no light.
- **The picture** (`dive_view.gd`, `dive_view.gdshader`): shafts of light, the blue thicker to the edges. The global
  `dive` (how far under, the surface's height) makes the water clear with a net of light on it (`water.gdshader`) and the land over the surface dark (`veil_ahead`); the picture sways a little (`CameraRig.sway`). The
  benchmark holds it on (`dive` of a case).
- **The bubbles** (`dive_bubbles.gd`, drawn over that picture): a soft handful with each breath let out, fewer as the air goes.
  A bubble belongs to the world: it rises from where it left the mouth, whatever the diver does next, and melts at the surface;
  those left behind are still seen after the diver came up.
- Tests: `tests/unit/player/dive_test.gd`, `run_tests -- dive leister security`.
