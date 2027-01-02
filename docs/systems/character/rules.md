# The character's rules, death, going far

Part of [The character: bag, strengths, skills, body, death, sprite](../character.md). The character's rules, the death screen's look, going far.

- The character is a chain of parts (each calls only itself and the parts before it; callers preload
  `character.gd`): `character_base.gd` (the limits, the state kept, what the owner fills in: `_where`, `say`,
  `_came_back`; `nag`, `note`, `lay`) ← `character_lights.gd` (`in_hands`, the lights held burning) ←
  `character_hazards.gd` (fire, hot cells, spines, falls, hardiness, `can_jump`, a vessel's pace) ←
  `character_needs.gd` (warmth, rain, spoiling, `act`, `give`, `eat`, sleep, beds, seats, `wear`, `throw_away`) ←
  `character.gd` (`update`, death, the sack and grave, respawning, `to_dict`/`from_dict`). The text below names
  the character as a whole.
- `src/shared/game/player/character.gd` — the character's rules (`in_hands`, `act`, `give`, `eat`, `wear`,
  `take_off`, `throw_away`, `die`, `revive`, `respawn_points` (with `find_respawns`: the last own bed —
  respawning lying in it, `Placed.lying_spot`, — then own and the team's campfires, `docs/systems/territory.md`),
  `to_dict` / `from_dict`); the signal `state_changed`. The death sack lies `SACK_DAYS` (5) game days: the
  fifth field of its record in `WorldData.drops` is the day (`Clock.now`) when it will vanish;
  `WorldActions.expire_sacks` (the session's step once per `Session.SACK_CHECK` s) removes it with its things
  from the loaded chunks (in a forgotten chunk — when it loads), and the character's `sack_ends` (beside
  `sacks`, in the save; for old sacks — for ever) remove the mark from maps even with no chunk
  (`_forget_old_sacks`, `forget_sack`). A sack taken not whole keeps its day. The death screen writes how long
  it will lie (`death.sack_days`); its things scroll there past two rows (`LOST_ROWS`). The player does not see
  their own sack while dead (`Props.own_death_changed`, user's pick 2026-11-30), others see it at once. Come back, they are led to it:
  its mark on the screen ([../ui/hud.md](../ui/hud.md), `SackMarks`) and, in the dark, `WayBack`'s light and sparks (below). A cross at the sack's place: the sixth field of the sack's record is who
  died (`grave_of`: the player's name, the cause, the day, how long they lived, the `life` counters above 0); the sack's copy adds whose it is (`by`, the player's number) and till when it is kept
  (`safe`, `Clock.now` + `SACK_SAFE` = 300 real seconds), both left off the cross. Who may take a sack
  (`WorldActions.may_take_sack`, asked by `pick_up_near` and `pick_up`; backlog 2р item 2): its owner and their team
  always; the others not while kept, then never in land of the owner or their team, in another's land by its
  «chests» right (`Territory.allowed`), anywhere out of every claim; a tap on a sack kept says
  `[this_sack_is_kept_for_its]`. A sack of an old save (no `by`) is anyone's. Everyone sees it.
  A sack, like all that is thrown away, lies on the floor under the feet (`lay`: `WorldData.ground_height` from the
  feet's level), in a house or a cave not on the roof or the hill over it. Where nobody gets to it `sacks.gd` takes it on (below).
  What a death takes is a rule of the world, `Rules.death_loss` (backlog 2р item 4, decision 228): `bag`, the default (the
  bag and the craft queue's materials go into the sack, what is worn stays on); `nothing` (no sack, `dying` is not told, so
  the queue stays too, and a cross stands there at once, as after a death with an empty bag); `all` (what is worn goes in as
  well, first in the sack: `Inventory.strip`). The record of such a sack names what was worn (`worn`, left off the cross): its
  owner taking it back is dressed at once (`WorldActions._worn_in`, `Inventory.put_on`), the backpack before the bag's things, so
  they all have room; a body slot filled meanwhile leaves the thing to the bag, and anyone else gets it all into their bag.
  `death.loss` and `death.worn` (what they lie in, drawn by `hands.gd`) are kept with the death; the death screen's «Lost»
  and «Stays with you» go by the first (`DeathScreen.STAYS`). A server's rule: «Death» in its window's «Settings», `[rules]
  death_loss` in `server.cfg`, `--death nothing|bag|all`; the worlds of a device: «Settings» → «Game» → «Death», in force at once.
  `going` — where the character is about to go (`Session.zones` makes the world there; request `prepare`).
- `src/shared/game/placed/sacks.gd` — a death's sack where nobody gets to it (backlog 2р item 3, decision 228): in water deeper
  than a man is tall (`DEEP`; in shallower it lies on the bottom) or under the ice, on ground that burns (lava), in a cell a
  body does not fit in (built over, a thing set down there), goes on to the nearest dry cell a body stands on that a
  way leads to: `_go` takes the columns ring by ring from the sack, over water, lava and the ground by a level up or down
  a step, through no wall and no thing higher than a jump (a shut door, a fence). Where the way ends at walls all round (a
  well, a crater, a lake under cliffs) it is the natural land over the lowest and nearest of them (`_edge`, a level up counts
  for `UP_COST` 4 cells). Not taken: a cell with a thing, a bush or another sack in it (`Placed.bare`), a slope the water beside is drawn
  over (`_awash`), land whose trees are not there yet. With no dry ground within `FAR` (64) cells it floats where the bag was lost (`Search.floats`),
  and is looked for again after `LATER_MS` (5 min; `AGAIN_MS` 10 s where land was not made yet). When: at once on a death (`fell`,
  `FELL_US` 4 ms of that tick), so mostly before the death screen is up, and every sack in the chunks held each
  `Session.SACK_CHECK` s (`look_round`), so one left on the ice goes ashore at the thaw and one of an older save too. A search takes
  `STEP_US` 0.5 ms a frame (`HELD_US` 2 ms while the world stands; `Runner` calls `step`): the whole circle, 12 900 columns, is ~50 ms on a PC.
  The owner's marks and the death screen follow (`Character.sack_lies`, known by `by` and the sack's day; also when
  it went while they were away), a teammate's list too; the screen says «waits on the nearest dry ground» once it lies farther than
  `DeathScreen.SACK_BESIDE` from where they fell. Nobody dies on land not made yet (`update`): the sack would be lost there.
- `src/client/view/marks/way_back.gd` (`WayBack`, held by `Sky.way_back`) — the first `TIME` (300 s of play, the last `FADE` 30 s
  going out) after a death, on the player's own screen alone: a soft light round them where they hold none
  (`Sky._update_torch`: `REACH` 5.5, `ENERGY` 0.75, as strong as the dark is), and, while a sack whose mark they have not
  put away lies farther than `NEAR` and it is dark (`DARK`), amber sparks drawn towards it (`Effects.lead`; the user's word
  2026-12-23: they stay in the world where they were lit, not on the player: a ring round one who stands, a tail behind the back
  of a walker, which goes on being drawn towards the sack). They are few by the sack
  (`LEAD_MOST` of them from `LEAD_CLOSE` 8 m on) and very few far off (`LEAD_FEW` from `LEAD_FAR` 40 m on). `Sky.hold_way_back`
  holds it all on for the benchmark and the shots `sack-way*`. Others do not see one by it and no beast fears it (`Sight` knows held lights only). It goes on after a
  world is entered anew: counted from `Character.born` by the clock.
- `src/client/view/effects/death_fx.gd` — a death's look behind the death screen (user's picks 2026-11-23): the body
  falls (`Player.DEATHS`, one at random, user's pick 2026-11-30: sat down, lay down and died; fell on the back;
  fell face down; the feet keep their place and the body goes over to the side; in water it lies as asleep;
  a world left dead shows it lying at once) and stays on the last frame (`Player.dead`), and one look of `DeathFx.LOOKS` is picked at
  random at each death, never the one before: a light rising over the body, dust blown off it (the body goes,
  `Player.dissolve` → `sprite.gdshader` `dissolve`), sepia with a closing vignette, flowers coming up round it,
  a ghost rising, rings running out over the ground, night falling but for a warm patch, moths, falling leaves,
  snow, a constellation of a figure over it, fog creeping in. The grade does the world's part
  (`grade.gdshader` `death_*`: `death_look` 1-based, `death_mix`, `death_time`, `death_at` the body in world
  pixels, `death_light`), the control draws the small things over the picture, a pixel of the low-res image
  each (`CameraRig.origin_px`, `view_scale`). At the moment of death the world slows (`SLOWEST` → 1 over
  `SLOW_FOR`, only in one's own world with no one else in it: `Engine.time_scale`), the world's sounds and the
  music are muffled while it lies dead (`Volumes.hush`), the sound `death` plays and the look's own
  `death_<look>` after `LOOK_SOUND_AT`; the clock is the real one. On coming back it fades out (`FADE_OUT`).
  The death screen's red shade is drawn only without a look. Shots `death-<look>` (`death_look`, `death_step`
  a frame).
- `src/client/ui/hud/death_screen.gd` — the death screen (user's picks 2026-12-10): the interface hidden, no
  pause menu over it (`Hud.toggle_menu`, `Away` sent to the background); alone in one's own world the game
  stands while the character is dead (`holds`: `Runner.held` stops the server's steps as the pause does, the
  world still made; Main's clock stands), a server's world goes on. The main menu opened from it shows alone
  and the screen comes back when it closes. Shots `death-menu`, `death-away`, `death-away-revive` (`away`), `death-nothing`, `death-all` (`death_loss`).
  It gives way to the death itself (user's pick 2027-01-02): it is `visible` at once, but shows nothing. From the moment the look begins (so
  after the standstill of a deciding blow) the interface fades off (`HUD_OFF`, `Hud.fade_to`), the body falls, the look has its main
  moment (`SEEN` by look, `SEEN_LEAST`; `SEEN_LYING` in a world entered dead, `MOST_WAIT` at most), then the panels come from the screen's
  edges and their parts one after another, the numbers of the life counting up (`_line_up`, `_pose`, by the real clock). Until all is there `_cover`
  takes the taps, so none presses a button by chance: once the body lies one brings the panels (`hurry`), the next all the rest (`finish`). A new look
  of a death with a later moment gets its line in `SEEN`. Back from the main menu it stands whole. A test or a shot calls `finish()`.
  The sheet of the falls is built with `Player.FALLS_US` of each frame: a step a frame left the dead standing for some 100 frames.
  While the player is dead no sign, cross or sack tells its words (`sign_labels.gd`).
- `src/client/game/trip.gd` — going far (user's pick 2026-11-16): `go(at, then)` asks the server to make the
  place ready (`prepare`), Main builds the chunks round it (`ChunkStreamer.set_focus`) and `then` runs once
  the chunks on its screen are built (`focus_built`) or after `MOST_MS` (20 s). The death screen's respawn
  buttons go this way (the button shows «Getting the place ready… N%»; the first point is built behind the
  screen already), and so do the test page's «Go» to a place (`Character.travel_to_column`) and «To the
  place of the last death» (`Settings.go_to_death`): the player goes on meanwhile.
  When the sack vanishes, `expire_sacks` returns where it lay, who died and whose number it was (the cross's `by`: on a
  server it is on their own map wherever they are, on another's once seen), and the session puts a cross there
  (`Placed.put_grave`: one of the items with `grave` by chance, at the base the wooden cross `core:grave`,
the stone cross, the headstone and the cairn, set at turn 0 (facing the camera's first turn); one already
standing keeps its look; in the sack's cell or the nearest
  free one within `Placed.GRAVE_REACH` (3) cells, a level above or below; no place — no cross). The cross's
  record (`grave`, cleaned by `Placed.grave_record`) goes into the save and to the copies as for signs; above
  the cross within `Placed.SIGN_READ` cells `sign_labels.gd` writes `DeathWords.grave_text`: «Here lies
  «name»», the day and how long they lived, the cause, the distance walked and the two biggest life counters
  — in the player's language; a cross no death is known of (day 0: an old sack's, a world plan's) says only
  «Here lies a traveller». While the sack still lies, it tells the same (2о item 6): `SignLabels.near_sack` finds
  the nearest death's sack (one with the sixth, `grave_of`) within `SignLabels.SACK_READ` (8 cells: the feet take a
  sack within `ActionsGather.PICKUP`, farther than `SIGN_READ`) in the client's `WorldData.drops`
  each look, and one panel shows `grave_text` over it (the nearest of the signs, crosses and that sack only). The
  setting «Who died here» (`death_words`, tab «Game», on by default) hides the words over crosses and sacks;
  on the maps the crosses are their own kind «Graves» (`Minimap.kind_of_mark`). A cross is not written on; one removed in build mode (`take_up`) vanishes,
  nothing goes into the bag. A death with an empty bag leaves no sack: the cross stands at once (`die`), beside
  the body. Fall damage (`_fall` in `update`): the height is counted from the level where the feet last stood
  (`Body.standing` — by the world, at the place the client sent, not by its word; a jump adds nothing), more
  than `Vitals.FALL_SAFE` (6) levels — `FALL_PER_LEVEL` (8 health) for each beyond (`Vitals.fall`, `hurt_by` "fall", «You
  crashed»); water under the landing place of 2 cells and deeper puts the fall out, of one — halves it
  (`Body.water_under`). A jump down faster than any fall (a teleport), the test's «jumps in the air» and
  `forget_fall` (respawn, `Player.teleport`) begin the count anew; on a leaning ladder (`Body.on_ladder`) there
  is no fall, the count goes from it. The test switch «Fall damage» (`Vitals.falls` off) makes every fall harmless; «Invulnerability» (`Vitals.harm` off,
  sent to a playtest server as `harm`, `Cheats.VITALS`) keeps health from going down at all.
  A plant that pricks (its `pricks`: a cactus, which is also `solid`) pricks a body touching it within
  `PRICK_REACH` cells or walking into it (`Body.bumped`): its `pricks` of health (`hurt_by` `plant:<id>`, the death
  screen «Pricked to death» with the plant's name), a push away from its root (`PRICK_KNOCK`, `PRICK_HOP`), and
  not again before `PRICK_PAUSE` (`_touch_spines`, asked of `Body.solid_near`); not while riding.
