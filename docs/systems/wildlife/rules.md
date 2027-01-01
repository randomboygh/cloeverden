# The rules of the beasts

Part of [Beasts](../wildlife.md). `wildlife.gd` and its chain of parts.

- `src/shared/game/beasts/wildlife.gd` — the rules, a chain of parts (decision 168; each extends the one before, callers preload `wildlife.gd`): `wildlife_base.gd` (the numbers, `Animal`, the floor and the water under a point, the list), `wildlife_herds.gd` (how many live in each district, see «Numbers by districts» below), `wildlife_spawn.gd` (the chunks' animals, the refill, the tamed), `wildlife_hulls.gd` (round the boats, see «Round a hull» below), `wildlife_run.gd` (see «Runs up a river» below), `wildlife_move.gd` (fires, senses, flocks, walking, flying, trees, the jostle), `wildlife_fight.gd` (the blow that lands, the attacks on people), `wildlife_feed.gd` (the bodies of beasts and who eats them; the birds that peck the ripe beds, `_pecks`, and the scarecrows that keep them off, `_kept`, `_scarecrow_near`), `wildlife_forage.gd` (who comes to food: [food.md](food.md)), `wildlife_day.gd` (hunger, water, rest, rain, looking up: [day.md](day.md)), `wildlife_homes.gd` (homes and young: [homes.md](homes.md)), `wildlife_company.gd` (the birds that keep their owner company: [companions.md](companions.md)), `wildlife_dog.gd` (dogs: [dogs.md](dogs.md)), `wildlife_drive.gd` (a dog drives the herd home: the same page), `wildlife_traps.gd` (caught in a pit or a snare: [traps.md](traps.md)), `wildlife_shore.gd` (freezing, fishing on foot: [bog.md](bog.md)), `wildlife_heights.gd` (keeping aside, circling, the whistle, the haystack, bouts of horns: [mountains.md](mountains.md)), `wildlife_caves.gd` (the halls under the ground, bats, the mole, the spider, the lurker: [caves.md](caves.md)), `wildlife.gd` (`update`, `_decide`, the AI's debug): `start(seed)`, `update(delta)`, `count(kind)`, `wanted(kind)`;
  `people` — all the players. Beasts belong to the ground: each chunk made to the end (`_made`: the stage
  `SHAPED`) in the square `SPAWN_REACH` of 80 cells around a player gets its own (`_settle_new` once per
  `SETTLE_EVERY` 1 s → `_populate_chunk`, nearest first, one chunk a frame, `SETTLE_MOST` (6 until WA-034: some 15 ms a frame on a phone), of the kinds that live in its biomes (`_kinds_in`, kept by the set of them): after a
  teleport or a respawn the rest come in the next frames, not in one long one; a count, not a time, so the seeded
  draws stay the same on any machine): of a kind — its `count` × `DENSITY` 0.1 (animals are ten times rarer than the data's counts say; `Wildlife.density`, the tests raise it) per square `ROAM` (`ROAM_CHUNKS` chunks),
  multiplied by the share of the kind's biomes in the chunk (2×2 points of the layout; one it `strays_to` counts as the
  share `strays`, `lives_in`) and by the share of the kind
  about in the chunk's district (`present`, see below), the fractional part is
  rolled; a fish (`under_ice_swimmer`) is not thinned by `DENSITY` (only by `density` as a share of it) and its `count`
  lives on `FISH_WATER_CHUNKS` 16 chunks' worth of water two cells deep (`_water_share`, every second column;
  the sea's water counts `FISH_SEA` 0.2, a chunk with a pond or a river in it at least `FISH_WATER_LEAST`, a whole
  chunk), so every pond, lake and river has its schools whatever land lies round it. A swimmer's biomes are its water's
  (`water_biome`): the sea's own, a lake's or a river's those of the nearest land (rings `SHORE_RINGS` over the kept
  chunks), since the layout names all open water the sea and its banks the beach: so a river through the taiga has salmon and no cod;
  in packs; no nearer than `START_AWAY` 8 units to people. While a chunk's ground is kept, its beasts
  live; with forgotten ground (`Session.DROP`) those that nobody sees leave too (`_leave`), and a chunk made
  again gets them again. The eaten, once per `RESPAWN_EVERY` 15 s, are refilled (`_plan_refill_of` notes each kind round one player a frame, `_refill_some` does
  `REFILL_MOST` 2 of them a frame; `_refill` does all at once, for the tests): if a kind is
  fewer than the shares of the chunks around a player give (each times its district's `present`: the killed do not come
  back), by more than the slack (`REFILL_SLACK`, at least the kind's flock size) — new ones come
  farther than `NEAR` on made ground; if more — the extra invisible ones leave (`_thin`, frogs thin out like
  that after rain); a beast with no viewer (`near` off: not on the screen of any player — the rectangle that
  the client sent with its input, turned with the camera, no more than `NEAR` 28 units in each direction,
  without a screen the circle `NEAR`; `look_from` is called by the session every `Session.LOOK_EVERY` 0.1 s) walks by steps once
  per 0.1 s (`FAR_STEP`), once per 0.4 s (`OUT_STEP`) when it is farther than `OUT_MARGIN` 6 units past every screen
  (`out`), at most `FAR_MOST` 16 such steps an update (after a long frame all are due at once; the next update
  starts where this one stopped, and a step is at most `LONGEST_STEP` 0.5 s long); a walker in the open deep snow
  is slowed by its mass (`snow_pace`: `SNOW_SINK` at `SNOW_HEAVY` kg, a light one `SNOW_LIGHT` of that, less on a
  fresh trail, as the player's `Body.weather_pace`), and thinks half as often (`FAR_THINK`; one coming into view thinks within `NEAR_THINK`); the pushes of bodies by mass (`_jostle`: the beasts near on the ground are sorted from west to
  east and each is checked only with those within reach to the east; the body's radius is stored in
  `Animal.radius`; `_shove` takes the floor from the beast's last look, like `_move`; `pushes` for the
  player). A beast has a number `id` (by it the client's copy knows it). The signals `born`, `gone`,
  `stepped`; `moved` — the beasts that stepped in the last `update` (by them the server collects a snapshot,
  `PlayerLink._snap`). Deciding (`_decide`), a beast goes through only the kinds that are a threat, food or
  its own to it (`_cares`), by the lists of beasts by kinds (`_kin`: dropped by every `_add` and `_remove`, rebuilt
  at the next ask, and also when the number of beasts is not the one they were collected for; a test that
  changes `animals` itself drops them too, `_kin_of = -1`).
- Stalking (`notice(a, sight, who)`, the user's pick 2026-12-02): a beast that fears people takes fright at a
  person nearer than `WARY` 0.6 of its sight (its whole sight once it flees); at `QUIET_NOTICE` 0.5 of that
  (a fish `FISH_NOTICE` 0.2, or none could be struck from as near as a leister reaches) while the person steps
  quietly (`Character.quiet`: the stick at no more than `QUIET_PACE` 0.5 of the pace, or standing, followed over
  `QUIET_SETTLE` 0.4 s; not swimming, not in a vessel), and less again by the Hunting skill
  (`SkillSet.stealth`, the skill's `stealth` 0.3 at the last level). The pace the server takes is what the client
  tells in INPUT (the stick's share), over a socket no less than how the body told went (`Player.asked_pace`), so a
  client that says «slowly» and runs is loud. On a computer a held key (`sneak`, Shift) walks at `Controls.SNEAK`
  0.4. Nothing is drawn for it: the beasts' behaviour shows it (the user's pick). Shots `stalk-deer`, `walk-deer`.
- Hunting: `in_front(at, dir)` — the beast on which a blow falls (the nearest on the ground within
  the hand's `Tools.blow_reach` ahead, point-blank — from any side, with `health` above 0), `hurt(a, power, from, by,
  lands)` — a blow: the beast loses `power` (a weapon's blow with the addition of the Hunting skill,
  `SkillSet.blow`) of health and flees `HURT_FLEE` seconds from the place of the blow (even one that does not
  fear people), taking fright only when the blow meets it, `lands` seconds on (half the swing, `BLOW_AT` in
  `actions_fight.gd`, frame 3 of the slash; a shot's flight; at most `LANDS_MOST`): till then it goes on as it
  went, so it does not bolt before the blade reaches it; without health it is removed (`gone`) at once. The blow is dealt by `WorldActions.strike` (the action button: a sword and a
  knife hit the beast ahead first, anything else in the hand — first only a beast point-blank,
  `STRIKE_CLOSE`, or, with a working tool, one that attacks (`AiRules.attacks`) as far as a sword reaches, and a far
  one at peace — when there is nothing else to do), it also puts the kind's carcass
  (`carcass`) on the ground; a kind with frames of death (`death`, the boar, the fox, the deer) lies there itself until the carcass is
  taken (the user's rule, 2026-11-20) by a hand: a tap on it (`pick_up`, hit round its middle) or the action button
  before it («Pick up», `body_ahead`, `take_body`; the user's pick, 2026-11-21), which waits while it falls and takes it
  by a press, not held on from the blow that killed it (`Controls.front_body`); the pickup by the feet,
  `pick_up_near`, leaves a body, `is_body`, which a kill in melee would else take at once: its carcass is a drop of its own where the beast stood, turned the way it went,
  naming the kind (`body`, and `tint`), which no heap joins, and the client draws it as the beast on its last frame of
  death (`Creatures.show_bodies`, below). `WorldActions.shoot` shoots a weapon with `range` (a spear, a sling, a bow): one
  `ammo` from the bag at a time (a spear is thrown itself). It is drawn first (`Protocol.DRAW` as the press begins,
  `SHOOT` with the point aimed at as it lifts; the server times the draw, `ActionsFight.draw_share` of the item's
  `draw` seconds): a weapon barely drawn flies `LOOSE_RANGE` (half) as far and hits `LOOSE_POWER` (0.4) as hard
  (`shot_reach`, `shot.power`), and the way it flies is turned by a random angle within the wedge `spread`
  (triangular, wider barely drawn or tired, narrower with Hunting; see character/skills.md). It goes toward the
  beast or the player the press locked on (`WeaponAim.lock_ahead`, the one under the finger, `Controls.animal_at`),
  else the point pressed, else where the player looks; it hits the first beast whose body the line passes within
  its radius + `SHOT_GRACE` (`Wildlife.on_line`; one up a tree or in a crown too, not one in flight) or the first
  player (`Fights.on_line`), if a solid cell has not stood earlier (a crown's leaves and the hit beast's own column do not stop it); what was
  shot lies at once on the ground where it fell (the client leaves it out of the drawing until its flight gets
  there, `Props._flying_to`) (shot out of a tree, the arrow and the body fall beside the trunk
  toward the shooter, through the leaves: `fall_spot`, `fall_through`), and the client draws its
  flight from the answer (`shot`, `Props.fly_shot`; an arrow leaves as the bow is loosed, on the third frame of
  the shot, half the swing later). Other players see the shot fly too (`Others._shot_of`). A weapon shoots its plain `ammo`
  unless the other hand holds what `stands_for` it (`Tools.shot_of`; a tap puts arrows there by the bow,
  `Controls.put_in_hand`, `Tools.loads`): a fire arrow ("Tools" `fire_arrow/`) hits harder by its `shot.power`, comes down
  where it is aimed, leaves its `spent` (a plain arrow), and as it gets there (`step_shots`, by the seconds of its
  flight) sets light to a cold campfire with fuel where the shooter may build (`placed_fires.gd`, `light_by_shot`), else
  to the grass or the tree there by `Wildfire.dryness` (`_set_light`; land claimed is kept off by the wildfire's own rules).
  Its fire on the bow, in flight and where it fell: `burning_shots.gd`
  ([camera-effects.md](../rendering/camera-effects.md)). Tests: `fire_arrow_test.gd`.
  A snowball ("Resources" `snow/`, `Tools.bursts`: the item's `bursts`) is thrown as a spear is but is a game, not an
  attack: no damage, no hunting, no fight's tag, no lost protection (`_burst_on`). It breaks up where it hits
  (`Props._burst_there`, `Effects.splat`) and lies nowhere; as it gets there (`step_shots`) a wild beast that would not
  fight back takes fright (`Wildlife.spook`) and any other player, whoever they are and whatever the server's mode, is wet
  and chilled a little by `shot.wets`, `shot.chills`, never past `PELTED_WET` and `PELTED_WARMTH` (`Character.pelted`).
  Tests: `snowball_test.gd`.
  A blow or a
  shot that hits names the beast in the answer (`animal`, its id), and the client draws it flinching as the
  blow meets it, an arrow as it arrives (`Creatures.flinch`, see below).
- The beasts among themselves (plan/design/creatures-ai.md, «Сценарии взаимодействия» 2). **Packs:** prey too big for one
  hunter but within `mass × flock[1] × PREY_RATIO` is food to its pack (`AiRules.is_pack_food`, `PACK` in `_sees`; not
  its own kind, not a person): hunted only while the pack within sight weighs enough (`_pack_mass`, the same sum
  `_strong_enough` takes against a person): two wolves take a deer, three a boar, none a bear; such prey fears the
  pack's kind (`is_threat`). **A chase tires:** fleeing or hunting spends `Animal.wind` (the species' `stamina`
  seconds, `STAMINA` 10 without one); spent, it goes at `TIRED` 0.6 of its speed and gets it back `BREATHE` 0.5 as fast
  while it does not run; a hunter out of wind gives up and starts a new chase only with `STAMINA`/2 back. A wolf (60 s)
  runs a deer (10 s) down. **Bodies** (`wildlife_feed.gd`): prey caught that is more than `WHOLE` 0.3 of the hunter's
  mass and has `death` frames and a `carcass` leaves its body where it fell (`_leave_body`: a drop like a person's
  kill, `{"n": 1, "body": kind}`, with the day it rots `ROT_DAYS` 3 on, which `WorldActions.expire_sacks` takes; the
  client draws it falling as a killed one), else it is eaten whole as before. The bodies on the ground are kept in
  `bodies` ([chunk key, drop]: `note_body` as they are left, a person's kill too, `ActionsFight._wound`; `find_bodies` at
  `Session.start_wildlife`; those taken are dropped every `BODY_EVERY`). A meat eater (not a swimmer, not a tame one)
  at least `SCAVENGE` 0.4 hungry that sees a body goes to eat it before it hunts (`_feeds`, state `eat`, a flyer flies
  there): its own kill, a wolf's for the crows and a fox once the wolves (a threat to them) are gone. By it
  (`EAT_REACH` past its body) it eats (`_eat_step`): its hunger falls by 1 in `EAT_TIME` 20 s and the body loses
  `MEAL` 0.2 of the eater's mass per hunger eaten (`left`, the share left, in the drop's data); past `GNAWED` 0.5 the
  body becomes its item's `gnawed` (a deer's carcass a small one), eaten whole it is gone. Every change reaches the
  players by `bodies_changed` → `drops_changed` (Session). The hunter's kill no longer feeds it at once.
- Climbers (`roost: trees`, the squirrel): at the trunk of the tree it ran to it notes the foot `foot` and its
  spot on the crown `crown` and goes up the trunk at `CLIMB_SPEED` 2 units/s (`_climb`, its paws going: the
  client shows its back going up and its front coming down); up there a person is as near to it as to its
  foot, so the crown's height does not take it out of their sight (it used to run down and up again on tall
  trees, flickering on the tops); once the threat is gone it sits `STAY_UP` 4–10 s and comes down the trunk
  the same way, back up if a threat comes again on the way.
- Fishing: `src/shared/game/hands/fishing.gd` (`Fishing`, the session's step in `step_things`) — lines in the water.
  `WorldActions.fish`: a rod (the class `rod`, `Tools.can_fish`) without a line casts a float with the action
  button (by a tap on water — where it was tapped) into open water within `range` cells (`water_ahead`,
  farther from the shore by `CAST_OUT` cells, `_cast_out`), with one bait from the bag on the hook (the rod's
  `ammo`); with a line in the water — pulls it out (`_pull`). A fish is a real swimmer with the field `catch`
  (the kind `creatures`, the bundle «Fish» and the perch): once per `LURE_EVERY` with the chance `LURE_BAIT`
  (with bait) or `LURE_BARE` (without) the nearest within `LURE_REACH` of the float swims to it (`Animal.bait`,
  the state `bait`: fears nothing else), at the float it bites for `BITE` seconds (`Character.bite`); one
  pulled out during the bite leaves the world (`Wildlife.take`) and goes into the bag as the item `catch`, and
  the client draws its flight to the angler (`shot`); one not pulled out eats the bait and flees from the
  float. The line is reeled in by itself if the angler moved away (`WANDER`), put the rod away, fell asleep,
  died or the water froze over its float. A rod's `lure` (items, 1 by default) multiplies the chance of a fish
  coming (`Line.lure`; the winter rod of the bundle `tools/ice_fishing` has 2), as do fish that are `eager` (those of a run, below). A fish comes only in its hours (`bites`, the parts of the day of `Clock.day_part`: dawn and dusk `DAWN_DUSK` of sun time each side of sunrise and sunset; out of them its `off_hours`, 0.2 by default: `Fishing.hours_chance`, the nearest one in its hours comes); a fish trap lures the same way, and far from every player it catches only kinds in their `seasons`. The knowledge book's fish card tells the hours and seasons once the fish is caught and marks the fish biting now in the list (`Fishing.bites_now`); the article `animals:fish_hours` opens with the first catch (the event `fish`, `AiRules.CATCHES`). A fish pulled out weighs what `Fishing.roll_weight` gives (its item's `catch_weight` [lightest, heaviest] kg at a roll raised to `WEIGHT_POW` 3, the power lowered by up to `SKILL_LIFT` of it by the fishing skill's share); the weight is said to the angler, and one of its item's `trophy` kg or more (about the heaviest tenth) comes out apart as a trophy: its slot's text is `Fishing.trophy_text` ("<grams>|<angler>", the player's name), so it stacks only with itself; the angler's heaviest of each kind goes to `Knowledge.records` (the `met` fact `records`, shown on the book's fish card). Trophies hang on a trophy board (`Placed.tap_trophy`, [crafting/placed.md](../crafting/placed.md)); in the bag they weigh what they were caught at (`Inventory.stack_weight`, `Inventory.is_trophy`) and their cells show a small gold cup (`HotbarSlot.star`; backlog 2г item 16, the user's picks 2026-12-17). The server tells the client about its line by
  the event `LINE`, the others — in `PEOPLE` (the flag `BITING`, the float's number last); the action button stays pressed («Reel in», at a bite «Hook»),
  the figure holds the rod stretched out (the blow frame `slash`), the line and its float are drawn by the client
  ([client.md](client.md), «The line and its float»).
- The float (the user's asks of 2026-12-23 and 2026-12-26): every rod has one of its own, one of `Fishing.FLOATS` 4 by chance, from its
  first cast on (`Fishing._float_for`). Its number, "1"…"4", is the text of the rod's slot (`Marks.own`, `Fishing.float_of`), so it goes
  with the rod by itself into a chest, a trade, the ground, a save; the maker's name and what a whetstone has ground off stand beside it
  (`Inventory.set_own`). Of several rods the one that wears next is cast (`Inventory.next_of`). `Character.line_float` says which one lies on
  the water. It says nothing of the catch.
- Fish ponds (`src/shared/game/hands/actions_pond.gd`, a part of the hands' chain; backlog 2г item 18, the user's picks
  2026-12-17): a full vessel with `fills_ponds` (the well's bucket) held, the action button pours it into the pit in
  front (`pit_cells`: the lowest open level of the column ahead and the air cells joined to it, on ground or water,
  closed all round, at most `POND_MOST` 64); the level turns to water at once when as many are poured as it has
  cells (`_poured`, not saved). A fish caught a little while ago in the hand (`fish_kind`: a swimmer's `catch`; `live_slot`: its stack younger than `ALIVE_DAYS` 0.25 of its spoiling, never a trophy; the user's pick 2Б) is let
  out over the water in front (`release_fish`, the client's action button sends `FRONT` instead of eating it:
  `Controls.pond_kind`): `Wildlife.release` as the player's own (`owner`, `stay` where it went in; saved with the
  tame ones), a sea fish (`sea_fish`: a biome of its `where: sea`) only into the sea, the others only into fresh
  water (`made_water`: a player's water is fresh). A fish of a pond (`pond_fish`) bites at any hour
  (`Fishing.hours_chance`), a net scoops it out (`net_swing`). `step_ponds` (the session's step) every `POND_EVERY`:
  in water frozen shallower than `POND_WINTER_DEEP` 2 they die; in spring and summer a pair of one kind and owner
  within `HERD_REACH` has a young one every `POND_BREED_DAYS` 3, while the pond (`pond_columns`) has `POND_ROOM` 4
  surface cells for each fish. The book's article `animals:fish_pond`. Test `wildlife_test._test_ponds`.
- Fire (`_find_fires` once per `FIRE_EVERY` 0.5 s over `Placed.scarers`, the things and lights whose item
  `scares`, kept as they are put and taken; `_fire_near`): burning campfires and fireplaces, placed
  lights and light in people's hands keep beasts with `fire_wariness` from 0.5 away for the `scares` of their
  item (world units; a fleeing one keeps `FIRE_WARY` times farther): a beast in this circle flees from the
  fire as from a threat and does not choose a place for a walk inside it. A hungry (`BOLD_HUNGER`) pack of
  meat-eaters in winter comes up to a light in the hand, but not to a campfire. To fish (`fire_wariness: 0`)
  fire is indifferent. `Wildlife.placed` is given by the session.
- Tame ones (`ActionsTame`, decision 178): an `Animal` has an owner `owner` (`Player.id`, −1 — wild), a place
  `stay` (INF — follows the owner), `fed_at`, `shorn_at`, its trust, name and nature ([bonds.md](bonds.md)). A kind with `tame_food` does not flee from a
  person with this food in the hand. A tame one does not fear people, flees only from threat beasts (lamps, torches and
  campfires do not frighten it: it only strolls round the flames, `_in_flames`),
  otherwise `_keep_by_owner`: keeps within `TAME_FOLLOW` of the owner (`owner_of`) or roams within `TAME_ROAM`
  of a place; without an owner it stays in the game. It is not led away by `_leave`, `_thin`, not counted by
  `_count_near`; on forgotten ground it waits. `tamed_list` / `add_tamed` — saving (the world's field «tame»,
  only numbers for JSON; before `start` they wait in `_kept_tame`), `breed` — a young one, `release` — a tame
  one from a live trap, released from the hand. Whose a tame one is and how it is kept is told to the players near
  (`Protocol.TAME`, [client.md](client.md)). One whose species `eats` is kept in a yard: [yard.md](yard.md).
- Attacks (`wildlife_fight.gd`, `_fights`, decision 178 item 3; the rules are shared, the kinds differ by
  properties): only a kind with `bite` (health per bite) goes at people — a boar, a bear, a wolf. One that
  does not fear people (`human_wariness` < 0.5) holds its place: to one who came nearer than `CLOSE` of its
  sight it stands and growls (`warn`, `WARN` s, the cry `alarm`, the attack frame, to the player «… threatens:
  step back»), if they did not leave — it charges (`charge`); one hit by it fights back (`_fights_back`, while
  health is above half), otherwise it flees. A `patient` one (a wild bull) lets people come up and stand by it: a blow alone
  rouses it, once the blow has landed (`lands`), and even then it first warns (`_warn_off`: it paws the ground and snorts for
  `WARN` s) and only then charges.
  A meat-eater hunts a person (`hunting`) when awake and very hungry
  (`BOLD_HUNGER`), and its pack in sight is stronger than the person (`_strong_enough`: the pack's masses, in
  winter ×`WINTER_BOLD`, as prey — `AiRules.PREY_RATIO`, against the person's mass ×`PERSON_WITS`, less by
  wounds, ×`ARMED` with a weapon in the hand): three wolves in winter go at a wounded person, not at a
  healthy one, in summer they pass by; but a hungry pack of three in winter goes for a healthy one too. How they then strike
  and how a pack hunts: [strikes.md](strikes.md). A blow that lands is `Vitals.wound(bite,
  "animal:<kind>")` (on the death screen «A beast mauled you»), a push `Body.knock`, «… attacks!», the signal
  `bit`. A defender falls behind after `DEFEND_BITES` bites or `DEFEND_RAGE`
  s, a hunter — when the prey is dead, unreachable or the rage (`HUNT_RAGE`, anew with each bite) has passed;
  after that `CALM` s it does not touch people. Fire (`_fire_near`) breaks off an attack; in water, in a boat
  (`riding`) and above a step a person is unreachable; a fence and a closed wicket, gate, door (a thing taller
  than a cell and a half, `_fenced`) are a wall for a beast: a pen keeps tame rabbits; tame ones do not
  attack. The rule `Rules.animal_attacks` (the switch «Beast attacks» on «Testing») turns it all off.
- Under ice: a fish (swims, does not fly and does not come ashore, `under_ice_swimmer`) in frozen water two or
  more cells deep swims under the ice (`under_ice`), appears there too; a duck and a frog — no.
- Depth: a fish (`dives`, the same as `under_ice_swimmer`) swims at a depth of its own, `Animal.dip` world units
  under the surface (or the ice), from `DIP` to `DEEPEST` cells and `BED_GAP` cells over the bed at least
  (`water_room`, kept as `Animal.room` by `_look_floor`); it goes toward `dip_to` at `DIVE_SPEED` (`_dive`, a step
  of `_move`). A new way takes a new depth `DIVE_CHANCE` of the times, a school keeps its lead's, a fright sends it
  down to the deepest, a line brings it to its bait, `HOOK` 1.5 cells under the float, so the float is seen over the fish that bites. Only `pos.y` changes: the client works the depth out from
  the water over the fish (`Creatures._sink`) and gives it to the shaders as the sprite's scale along y past 1. The
  fish is drawn after the water by `sprite_water.gdshader` (`whole`, the sprite's `material_overlay`), in up to three
  steps more of the water's colour the deeper it is; its `sprite.gdshader` picture (`shadow_only`) only casts the
  shadow on the bed. Only a fish near the surface jumps (`WaterEffects.FISH_JUMP_DEPTH`). Under ice the fish shows
  faint (every other texel, tinted to the ice: `ice_amount`), darker but whole under clear ice, as is in an open hole.
  The shots `fish-depths`, `fish-ice`, `ice-holes`.
- Winter fishing (the user's ask of 2026-11-15): `src/shared/game/nature/ice.gd` (`Ice`, the session's `ice`, a step of
  `step_things`) keeps the holes in the ice, `WorldData.ice_holes` (column → the day it was cut, -1 for a crust;
  saved in world.json as `ice_holes`, `Ice.to_saved`/`from_saved`). A tool of class `ice` (`Tools.cuts_ice`: the ice pick of stick and stone, the copper ice auger of power 2
  twice as fast; bundle `tools/ice_fishing`) cuts the column of frozen water ahead (`ActionsWater.ice_ahead`,
  `cut_ice`, through `act_in_front` and `dig_at`) in `HOLE_WORK` blows of power 1, where the water is `DEEP` cells
  deep at least (`Ice.why_not`); an open hole is open water: `WorldData.frozen_at` is false there, so the surface,
  the body (it falls in, gets wet, swims out onto the ice), the fish (`water_room`, `_floor`) and the line
  (`Fishing._holds`) see water. In a frozen world a rod is cast into the open hole nearest the tap or the body within
  `HOLE_REACH` cells (`_fish_hole`), the float in the middle of the hole. A hole skins over `SKIN_DAYS` after it
  was cut, one blow breaks the crust; the water thawed, the holes are gone; at most `MOST`, the oldest crusts go
  first. The server sends them by the event `ICE_HOLES` (`Ice.to_list`/`take_list`, checked, those in the client's chunks;
  nothing over the loop, where the world is shared); `src/client/view/effects/ice_view.gd` (`IceView`) gives the 12 nearest holes and the 4
  nearest burning fires to `water.gdshader` and the fish (`shaders/ice.gdshaderinc`): the ice is drawn with clear
  patches a little darker than the rest (`ice_clear`, a fifth or so), clear round a fire (`THAW_REACH`), an open hole as water with a rim
  of broken ice, a crust grey; a hole with another beside it (`IceView._beside`: thin ice given way, `Ice.break_at`)
  is torn: its column's square with rounded corners and a ragged edge (`ICE_TORN_*`), so the holes beside each
  other make one ragged hole, broken floes adrift in it.
- AI debugging (decision 184): an `Animal` has a cause `cause` — what it flees from (`person`, `fire`, `hurt`,
  `alarm` or a beast's kind), whom it hunts (a kind), `graze`, `lead`, `owner`; it is set by `_decide`.
  `mind(a)` — what is on a beast's mind (the state, the cause, and in a fight with a person `hunt_person` or
  `defend`, hunger, health, the goal, what it flees from or goes to, the leader, the owner, rage, calm, stands,
  wounded, sight, at what distance it fears people and growls, whether it thinks every step), `minds_near(at,
  reach)` — all near. The server sends them by the event `MINDS` once per `PlayerLink.MINDS_EVERY` 0.25 s
  within `MINDS_REACH` 30 units while the player asked (`AI_DEBUG`: in single player always, on a server only
  to the host — `Requests.may_debug`). `src/client/view/shaders/ai_debug.gd` (`AiDebug`, the switch «Beasts' AI
  debugging» in «Debug», F4) draws over the beasts a caption (what it does and why, hunger, health; the
  interface's letters, outlined, the size of the names over the people, on a layer under the HUD) and lines:
  to the goal (grey), from what it flees or whom it goes at (red, orange on a hunt, green to a float), to the
  leader (blue); a tap on a beast selects it (`pick`, the hands do nothing meanwhile): a detailed card and
  circles on the ground — sight (white), «fears people nearer than» (yellow), «growls nearer than» (red). The
  line shader is not warmed up beforehand (debugging). `reread()` — the kinds were reread (hot reload): the
  caches `_seen`, `_caring` anew, beasts of dropped kinds leave.

## Numbers by districts

`wildlife_herds.gd` (decision 47, round 8: no timers; plan/design/creatures-ai.md «Популяции и плотность»). The land is
cut into districts of `DISTRICT` 256 cells (128 m) each way (`district_of`, `district_of_chunk`); each keeps, by kind, its
numbers as a share of what its land holds (`numbers`, 1 full; `held` — how many that is, from the shares of its settled
chunks). Only districts short of full (`herds`) or frightened (`fear`) are kept; every other is full.
- A beast killed by a person's blow or shot (`hurt` with `by`) takes `1 / held` (at least `LEAST_HELD` 0.5 held) off its
  district and frightens it by `FEAR_KILL` 0.3; one taken on a line or in a live trap (`take`, a far trap's catch:
  `lose`) only takes its share off. The beasts' own kills and the tamed are not counted.
- `present` = numbers × (1 − fear, at most `FEAR_MOST` 0.8): the chunks' animals and the refill come by it, so a
  district hunted out gets none, and a frightened one fewer (the extra unseen ones leave by `_thin`). A far trap catches
  by it too (`ActionsTame.far_catch_chance`).
- `step_herds` (from `update`, at most every `HERDS_EVERY` 0.05 days, one step counting at most `HERDS_MOST` 7 days):
  what is missing comes in from around, `WANDER_IN` 0.02 of it a day all the year; in spring the young of those left
  are born, logistic, `brood` (young a year for each grown one, data) / `DAYS_PER_SEASON` a day; a hunter whose prey
  (`_food_in`: its prey's numbers weighed by how many the district holds of each) is under half leaves, up to
  `HUNGRY_LEAVE` 0.1 a day; fear fades by `FEAR_FADE` 0.23 a day (half in three days).
- Saved with the world as `herds` in world.json (`herds_to_dict`, `herds_from_dict`: a row not of its shape is left out).
  Tests: `tests/unit/beasts/wildlife_herds_test.gd`.

## Runs up a river

`wildlife_run.gd` (a part of the chain between the hulls and the moving): the animals a rare phenomenon brings up the
rivers, now the salmon run ([phenomena.md](../phenomena.md), its record's `runs`, `run_most`, `shoal`, `biomes`). One of a run is
an ordinary `Animal` with `run` (the phenomenon's id); it is beside the numbers by districts, so `take` of it takes nothing off them
and `_thin` lets it be. `Wildlife.currents` (Session) gives the rivers' currents; without them (a unit test's world) no run comes.
- **The way** (`Way`, one for each player): points on the river's middle every `RUN_STRIDE` 8 cells, `RUN_REACH` 80 cells each way,
  each with the way up, against `Currents.at`. It is found once, a point a tick (`_find_ways`): a point is dear on a phone and a
  far one waits for the end of its river to be looked for (`Currents.waits`); walking `RUN_AGAIN` cells on adds and drops only
  its ends; `top` and `mouth` say where the river ends. The middle is `Currents.middle`'s, the zero line of the river's own noise,
  told also in wide bends and where rivers meet, whose water stands (no current): there and through a lake the way
  goes on along the line. Where it stands by the player themselves the way up is told a little farther along it, by a current or by
  higher water (`_way_up`), else by where the sea is (`Currents.rises`). Where the player's own place tells of no river (past
  where it begins), one is asked for round them (`RUN_ROUND`). Without these no run came to 11 banks of rivers in a hundred, now to one
  in 400 (world 20261018).
- **Shoals** (`_bring`, once a `RUN_LOOK`): while fewer than `run_most` × the phenomenon's wave are within `RUN_KEEP` of a player,
  a shoal comes at a point of the way out of everyone's sight (`_on_screen`; wide as it is, none of it on a screen's edge), down the river of the player if there is one. Of the
  run's kinds it is of those that live in the land by the river there (`_runs_there`: the land of the record's `biomes` nearest
  the river in rings of `RUN_SHORE`, the kinds whose own `biomes` name it), by a land of none of them of those of the way's
  nearest point that has some (`_runs_by`). The sockeye, the Atlantic and the pink salmon have about a quarter of the rivers each, by the
  last quarter no run comes.
- **Going up**: `_aim` turns it along the way, back to the middle from `RUN_WIDE` cells off it; `RUN_BANKS` 0.35 of them keep to the
  shallows by one bank or the other (`Animal.bank`, water `BANK_DEEP` 2–3 cells deep), the rest to deep water. Under water
  higher by `LEAP_STEP` or more it gathers (`Animal.under`, `LEAP_GATHER`) and leaps (`_spring`, `Animal.hop`, `lift`): a rapid is
  got over with `RAPID_LUCK`, a fall with `FALL_LUCK`, never one higher than `LEAP_MOST`; one that fails falls back into the
  water it left. On flat water it leaps for play (`LEAP_PLAY`). Where the river begins it stays `TOP_STAY`, then goes down the
  river, its water carrying it over the falls, till no one sees it.
- **Caught**: `eager` (creatures) multiplies the chance of a float and of a fish trap near; it bites at any hour. A trap far from everyone
  asks `run_kinds(cell)`. `speared`: how surely a leister takes it, 0.75 (an ordinary fish 0.4): see below.
- Test `tests/unit/beasts/wildlife_run_test.gd`: a river of its own in a taiga, its currents given (`River`), standing water of it, and the
  middle of rivers of the real land.

## Up the rocks

A beast walks up and down a sheer step of one cell (`MAX_STEP`). One whose species has `step_cells` over 1 (the goats: 2) goes up and
down that many (`WildlifeMove._step_of`), so it gets away over ledges from what cannot follow.

- **The leap** (`_move`): onto a higher ledge or down from one it is lifted for `LEDGE_TIME` s, `LEDGE_HIGH` at the most (`Animal.ledge`).
- **Fleeing** (`_flee_up`): of the ways `FLEE_TURNS` off from the threat it takes the one that brings it highest within `FLEE_FAR`, a
  ledge others do not climb counting `LEDGE_WORTH` more; over flat land it runs straight away, as the others do.
- **A kept one** told to stay goes up one cell like the others, so a wall of two holds it; one that follows its owner climbs. A fence
  holds them all, wild ones too: they do not climb what is set down.
- Pushed aside (`_shove`) and looking for a way home (`WayHome`) it keeps to one cell.
- Test `tests/unit/beasts/yard_goat_test.gd` (`_test_ledge`, `_test_kept_down`, `_test_flees_up`).

## Round a hull

`wildlife_hulls.gd` (a part of the chain between the spawning and the runs): what swims keeps clear of the rafts and boats by the
people (`Wildlife.vessels`, the session's `Vessels`), moored or under way: fish, ducks, frogs.
- **Where a hull is** (`Hull`): the line of its keel and the half width round it, out of the item's `hull`. Those near are looked for as
  often as the fires (`_find_hulls`); a rowed one is where its rower is, whom its record follows but twice a second (`_step_hulls`,
  `vel`: how fast it goes).
- **Round it** (`_round_hulls`, called by `_move`): one whose way would meet a hull within `HULL_AHEAD` s turns along its side, to the
  end it would pass by; right before the middle to the side its number says, so a shoal parts in two. Before a hull coming at it it
  goes `HULL_DART` times as fast as the hull, as far as it can (`speed`). It comes no nearer than `HULL_CLEAR`. It turns no more
  than it must: once its way leads past the hull, and from the start where it does, it swims on as it went, close by the side
  (the user's pick: a shoal that gave way from afar left a bare ring of water round the boat).
- **Beneath it** (`Animal.beneath`, `HULL_BENEATH` s): where the land stops one on its way round (a boat by the bank, or across a brook)
  it goes straight on under the hull, and so does one on its way to a float or a trap (`bait`). It is drawn under the whole vessel
  ([client.md](client.md)).
- No leap of a run is made that would come over a hull (`_over_hull`), and a bird coming down on the water comes down beside one
  (`_beside_hulls`, called by `_fly`).
- Test `tests/unit/beasts/wildlife_hulls_test.gd`: a raft, a boat and a canoe rowed into a shoal, a boat moored across a river and one that
  takes the whole of it, a way that leads past a hull, ducks, frogs and roach on a lake.

## The flight of the flocks

`wildlife_flight.gd` (a part of the chain between the runs and the moving): the birds a rare phenomenon brings overhead ([phenomena.md](../phenomena.md),
its record's `flocks`, `flies`, `flocks_a_day`, `flock_lands`). A bird of a flock is an ordinary `Animal` with `run` (the phenomenon's id)
and `flock` (its flock's number in `Wildlife.flocks`); it is beside the numbers by districts, as the fish of a run. In the air its
`state` says what it does and goes to the clients with its place, nothing new over the net: `wedge`, `glide` (coming down), `brake` (its
feet out), `patter` (running over the water to rise).
- **When** (`flights_of`): of the world's seed, the record and the day, none to two a day, each at an hour of its own between
  `FLOCK_HOURS` (from the dawn to the late evening: the last of them pass by the moon), none before the phenomenon begins and one for
  certain on that day (or the next, when less than `FLOCK_FIRST` of it is left). The hour come (`_flock_due`, looked at once a
  `FLOCK_LOOK`), a flock is sent over each player, those within `FLOCK_SHARED` 24 units of one another have one together, those deep
  under the ground none (`_watchers`); a night slept through brings none.
- **The wedge** (`Flock`): of the record's kinds one that lives over the player's land (a kind without `biomes` lives over any), as
  many as its `flock`, `rank` units apart on two arms (`wedge`: no two alike, one arm longer now and then). Its leader starts
  `FLOCK_FROM` 46 units off, past any screen, passes the player no farther than `FLOCK_ASIDE`, its way north or south give or take `FLOCK_SWAY`,
  and it is gone past `FLOCK_KEEP` from everyone. It keeps `FLOCK_HIGH` 6 units over the highest ground and crowns ahead. Each bird drifts a
  little about its place (`_in_rank`).
- **On whose screen**: what is high is drawn as far up the screen as it is high, so whether a bird in the air is near anyone
  (`Animal.near`: its place told and stepped every tick) is asked with `FLOCK_SEEN` of its heights to spare (`look_from`); by the ground under
  it alone it moved in jumps along the lower edge.
- **Coming down**: `flock_lands` of the flocks, where there is room (`_down_spot`): open water 0.4 units deep or more for a kind
  that `swims`, else open grass as it grew, no roof, no floor; level, and farther from everyone than a person frightens it from. Over the last
  `DOWN_LEN` 15 units the wedge breaks, each bird to a place of its own, slower and lower, braking over the last `BRAKE_LEN` (`_glide_down`).
  Then it is any bird of its species till `FLOCK_REST` is over, by night till the morning, or till one of it takes fright: they rise
  all together (`_rise_flock`), one after another, and gather into a wedge again.
- **Down**: each bird that rested `SHED_REST` leaves what its species `sheds` by `SHED_CHANCE` on the nearest dry ground, less often
  the sooner it was frightened off (`_shed_flock`, the signal `strewn` tells the chunk); it lies as long as nature's things do.
- **The bird call** (an item with `bird_call`: how many cells off it is heard; `Gestures.BIRD_CALL`, [hands.md](../interaction/hands.md)): `blow_bird_call`
  asks the nearest flock on its way within that, each flock once: it turns no faster than `CALL_TURN`, comes round when it is too near,
  and comes down at the nearest fit place of `CALL_TRIES` that lie evenly round who blew (`_call_spot`), one on their screen first
  (`DOWN_INSIDE`: the client tells its screen 4 units wider than it is). Who blew is told whether it comes, goes on, has nowhere to
  come down, or that none hears.
- Held by the playtest page (`Calendar.PINNED`) a flock comes every `FLOCK_PINNED` 20 seconds, and comes down only while none rests.
- Test `tests/unit/beasts/wildlife_flight_test.gd`: a meadow with a lake of its own.

## A leister

`actions_leister.gd` (a part of the actions between the net's and the pond's), a tool of class `leister` (`content/tools/leister`): the action
button, or a tap on the water, thrusts it at a fish in water no deeper than `Fishing.LEISTER_DEEP` 3 cells or up in a leap
(`Fishing.leister_takes`), within the tool's `reach`, two cells over the ground from the feet (the user's pick 2026-12-22: one wades
in after it): the one nearest the spot tapped, else the nearest ahead (`Fishing.leister_fish`; the client asks the same of its copy and outlines that one, `src/client/input/work/fish_aim.gd`).
- **The strike** (`thrust`): whether it hits is rolled at once, `Fishing.leister_chance`: the kind's `speared`, the misses made fewer by
  the skill of Fishing (its `aim`, `SkillSet.aim`). The points are in the water `LEISTER_LANDS` 0.5 of the swing later (`step_thrusts`, each
  tick: `Session.step_wildlife`), and only then is the fish out of the water and in the bag, as one off a rod (`Fishing.land`, `_landed`:
  the weight, the trophy, the practice). One that hit takes `LEISTER_OFF` 0.7 s more, to take the fish off.
- **Fright**: the fish within `LEISTER_SCARES` of the points flee for `LEISTER_FRIGHT` s, hit or miss, so an ordinary fish is
  stalked and struck once, while the salmon of a run keep coming.
- The points never come down past the reach (`_drawn_in`): a fish going away is struck at the reach's end, a tap up to half a cell
  past it too, a farther one is «too far».
- A thrust costs a swing's stamina; one at a fish wears the tool and teaches Fishing, one at water with none does neither. The server checks
  the reach before it looks at the water there (`_thrust_water`, `security_test.gd`).
- The request is the action button's own (`DIG` at a spot, `FRONT` ahead), its reply says `at` (where the points come down), `fish` and
  `caught`, and the client splashes by them ([client.md](client.md)). Test `tests/unit/hands/leister_test.gd`.

## A cast net

`actions_net.gd` (a part of the actions between the leister's and the pond's), a tool of class `cast_net` (`content/tools/fishing_net`: three, 3, 4
and 5 cells wide, opened by Fishing 5, 7 and 9): the action button, or a tap on the water, throws it from a bank or a boat onto open water within the
tool's `range` (`throw_net`): where it was tapped, a farther tap at the range's end, else over the fish ahead with the most others round it (`_shoal`),
with none in sight as far out as the water goes. Not on ice.
- **Its times** are `NetCast`'s (`net_cast.gd`), shared by the server and the picture: it falls at `FALLS`, sinks till `SUNK`, is drawn in by `PULLS`
  pulls till `DRAWN`, back in the hand at `LIFTED`; the hands are busy till then (`NET_TAKES`), one net at a time. `step_casts` runs each tick.
- **What it takes**: only the fish that swim there, no bait. As it falls each under it stays by `net_chance`, 0.3 with no skill to 0.9
  with all of it (0.6 at Fishing 5); the rest and those within `NET_SCARES` of its rim flee. One on a hook or in another's net is left.
  Those in it go where it goes (`_draw_fish`), and into the bag at `DRAWN` (`Fishing.land`), each a fish caught.
- **No trophies**: these are a rod's and a leister's (the user's pick 2026-12-29); a net's heaviest fish is weighed just under one.
- **Let go** (`let_net_go`): one who goes `NET_WANDER` from where they threw it, puts it away, sleeps, dies or leaves loses what is in it;
  the fish swim off, and so do those the bag has no room for.
- A throw costs a swing's stamina, wears the net by one when it is back and gives Fishing the points of its time and of each fish.
- `who.line` is its place while it is out, so the others see it with no field of its own in the protocol. Test `tests/unit/hands/cast_net_test.gd`.
