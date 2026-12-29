# Respawn, PvP, abandoned land (Т4–Т6)

Part of [Teams and territory](../territory.md). Respawn at the team's campfires, PvP, the peaceful circle round the
start, duels, the host's journal of fights, the decay of abandoned land.

**How it is built (Т4: respawn at the team's campfires, leaving the game)**
- A campfire placed from the bag remembers who placed it: `by` of the `Placed` record (the player's number, 0
  in single player; the start camp's campfire has none), stored in the save and goes to the client in
  `record`.
- `Character.find_respawns(placed, teams)` collects `respawns`: the last own campfire first («At your
  campfire»), then the last campfire of each team member («At «Anya»'s campfire»»), no more than
  `RESPAWNS_MAX` (4); an extinguished one counts too. `respawn_points()` is these and at the end the start
  (`home`, `find_home`: beside the campfire of its camp; on a server whose start has lost it, the start itself, never
  the campfire some player set down). A respawned one stands beside the campfire: `Placed.stand_by` — the first cell around
  the thing (`Placed.beside(size)`, east first) with air for two levels above solid ground.
- The server looks for them only for a dead player: `PlayerLink.flush` before the event `you` (the field
  `respawns`), and to a dead one it sends it again when a campfire with `by` appeared or vanished and when the
  team changed. The client (`src/client/game/character.gd` `take`) takes the list, the death screen gives a
  button per point.
- The request `revive` no longer puts anywhere: `Requests._revive_at` returns to the respawn point nearest to
  the named one, found anew, or to the place of death, if it was asked for (the switch of the check page «and
  where they fell»).
- Leaving the game (`Server.linger_of`): on one's own land or the land of one's team (`Territory.at_home`) the
  character leaves the world at once, outside it stands `LINGER` 30 s — both on a cut link and after `bye`. The
  button «Disconnect» in the multiplayer menu is captioned «leaves at once» or «will stand 30 s».

**How it is built (Т5: PvP)**
- `src/shared/game/people/fights.gd` (`Session.fights`): a player hits a player. A blow — by the action button
  (`WorldActions.strike`): as far as the item's `blow_reach` past the body (`Tools.blow_reach`):
  a sword 1.4 units (`STRIKE_REACH`), a knife and a fist 0.9 (`hand_blow_reach` of the start; decision of 2026-12-28); a working tool (`Tools.fights`: an axe, a pickaxe, a shovel, a scythe, a sickle, a hoe, an ice pick)
  hits a player only in a fight with them (`Fights.in_fight`: both tagged, or their duel; the user's ask 2026-12-27), so
  that work next to others does not wound and a fight is not begun with one. In a fight it reaches as far as a sword and
  has its item's power, but a blow takes at least `TOOL_BLOW` 0.5 s, about half of what the sword of its metal does; a
  foe up to `MISS_BY` out of reach is missed (`miss_with_tool`), no hole is dug. A blow of a sword or a knife held on before it is let go
  (`Protocol.DRAW`, `ActionsFight.drawn_blow`) is up to `STRONG_BLOW` (1.5) times as strong after the item's `draw`
  seconds. A shot (`WorldActions.shoot`: a spear, a sling, a bow, drawn as long as the press is held) hits the
  nearest on its scattered line — a player or a beast. The damage is `Rules.pvp_damage` (4; skills do not strengthen a blow at a player,
  `docs/balance/GAME_BALANCE_DESIGN.md`) per each unit of the weapon's strength (`Vitals.wound`, the cause
  `player:<name>` — on the death screen «You were killed · player «…»»), a blow knocks back (`Body.knock`), to
  the one hit — the line «… hit you». A snowball is no blow: it may be thrown at anyone anywhere
  ([wildlife/rules.md](../wildlife/rules.md)).
- Whether one may hit (`why_not`): the server's mode `Rules.pvp` — `off` (nowhere), `land` (by default:
  outside claims everywhere, in a claim — if the owner gave the right «Hit players», `Territory.allowed`),
  `all` (everywhere); one's own by team — never (the blow just goes past, to a beast or work); a newcomer —
  no, while they have protection (`protection_left`: the first `Rules.newcomer_minutes` 120 minutes of play in
  the world, until they themselves hit or took it off themselves — the request `fight_brave`, the button
  «Drop the protection» on the «Team» tab). One who hit loses their protection. A boundary post does not end it
  (decision 243, 2026-12-22; before, land of one's own did): without a post anyone opens the newcomer's chests
  and may claim the ground under their house, so the post is to be set early.
- The fight tag: both who fought are marked for `Rules.fight_tag` 45 s (`tags`); a marked one cannot enter
  land where the owner has not given the others the right to hit players (`closed`): `step` (from
  `Session.step_players`) returns them to where they stood outside such land.
- Saved in the server's `world.json` (`fights`: how much each played and who took off protection), the tags —
  not. The mode is `[rules] pvp` in `server.cfg` (`Config.rules`, `Config.pvp`), `--pvp off|land|all` from a
  terminal, the row «PvP» in the «Create a server» window. The event `fight` [mode, minutes of protection,
  seconds of the tag, seconds of the protection after a death] → `game.team` (`take_fight`); the «Team» tab writes the
  server's mode and protection. A player sees both before joining, on a card at the first entry and when the host
  changes them ([server-facts.md](../network/server-facts.md)).

**How it is built (the peaceful circle and the protection after a death, queue 2щ item 3, decision 243)**
- `src/shared/game/people/peace.gd` (`Session.peace`): the columns within `Rules.peace_radius` 32 cells (16 m, 0 none) of the
  point newcomers come in at, at every level. Only a server's world has it: `Peace.spots` (the start, then the things of
  its camp) is filled by `Session.from_saved` and empty in single player. The start is kept in `world.json` (`start`,
  one of `Session.SERVER_PARTS`): the free spot by it is looked for anew at each start of the server
  (`Session.start_kept`, `server_main.gd`) and used to move off ground built over.
- In the circle nobody hits a player, whether the one hitting or the one hit stands in it (`Fights.why_not`; a bow
  reaches over its border), in both modes with fights; a duel by consent is fought there. One with the fight's tag is
  put back out of it (`Fights.step`, `_shut`). Nobody claims a square whose middle is in it (`Territory.can_claim`,
  `paint`), whatever the mode; a claim from before stays its owner's and does not grow.
- The start's own land, within `Peace.KEPT` 6 cells (3 m) of each of the spots, stays as the world made it, so nobody is
  walled in or falls into a pit where they come in: nothing is set down, laid, drawn as a ghost, planted nor dug there
  (`Territory.may` → `Peace.lets_build`); what players had built there may be taken down. A radius of 0 opens it.
- The camp of the start (`Placed.camp_things`: of `Starts.START.camp`, put down by nobody, so with no `by`) is everyone's
  on a server, also with no circle: the fire is lit and fed, the chest used by all, nobody takes them away, moves
  them or puts the fire out (`Placed.lets`, `Peace.is_camp`; the client hides the buttons by `Land.everyones`).
- One come back to life (`revive`) is hit by nobody for `Rules.revive_shield` 60 s (`Fights.shield`), wherever they came
  back; their own blow at a player, any shot, and taking what is a stranger's end it (`drop_shield`, `took_from`: out
  of a chest or a sack, or a thing itself, `Requests._took`, by who set it down, else by the claim's owner; not one's
  team's, nobody's or `open_to_all`, nor putting something in), and so does another death. None in single player and
  with PvP off.
- The client: the welcome's `start` (`Land.take_start`) and the server's rules make the same circle of `game.land.peace`.
  Its border on the ground is pale stones (`src/client/view/marks/peace_view.gd`, the user's pick of three; a blue line round
  each was tried and taken off), one some 3.4 cells from the next, on the ground or half in the water, a step aside from a
  tree or a thing. The stones of a chunk are one mesh, with no contour, laid once the chunk is drawn, a chunk a
  frame at least, and again where a cell or a thing by them changes; the tall grass is drawn low round them and not at
  all under them (`WorldData.low_grass`, [foliage-trees.md](../chunks/foliage-trees.md)). On the map and the minimap the
  border is a ring (`Minimap.draw_peace`).
- In the build mode the start's own land shows as red sheets (`PlanGhost.lay_sheet`, some cells a frame), and a figure
  drawn over its edge shows red there, with no legs, soil nor cut ground of it (`BuildBlueprint._off_start`): the server
  draws none. Walking in and out of the circle is said (`Land.peace_crossed`, `LEFT_BY` 2 cells of slack).
- What is left of the protection is a tile with its seconds in the state panel (`VitalsPanel.shield`), its beginning and end are said
  (`Team.shield_changed`). Whom nobody may hit now, newcomers too (`Fights.safe`, the flag `SAFE` of `people`, never with
  one told as a shape in the dark), has a shield by the name (`Others.safe`) and a blue line round the figure
  (`Others._draw_contour`, `SpriteOutline`, the user's pick; not one's own figure nor a teammate's), and is passed by when
  a weapon locks on (`WeaponAim._spared`).
- The rules are rows of the server's window, section «Fights» (`HostScreen`): «Peaceful circle», «After death». The
  server's card tells of the circle before the first fight ([server-facts.md](../network/server-facts.md)).

**How it is built (duels by consent, queue 2ж item 8, decision 218)**
- `src/shared/game/people/duels.gd` (`Session.duels`): «Вызвать на дуэль» in the menu of another player
  (`PersonMenu`, within `Duels.REACH` 12 units; shown while the server's `Rules.duels` is on) → `duel_ask`; the
  other gets the card «Боря вызывает вас на дуэль» with the rules in a line under it, one more kind of the asks
  over the game (`AskList`, `KINDS`; 30 s) → `duel_answer`; one turned down waits 20 s to challenge
  again. After the yes `COUNTDOWN` 3 s, then the two may hit each other whatever PvP, teams or a newcomer's
  protection say (`Fights.why_not` asks `fighting`; a blow during the countdown: «Дуэль ещё не началась»). A duel
  blow tags nobody and takes no protection; the blow that would bring the other to `LEAST` (1) health or below
  ends the duel instead (`Duels.blow`), the striker the winner. A third player hits a duellist only as PvP lets
  them; beasts, falls and fire still kill (the duel then breaks off).
- Other ends: «Сдаться» (`duel_yield`), one farther than `SLACK` 24 units from the duel's middle gives it up,
  `LENGTH` 180 s a draw, death or leaving breaks it off. At the end both get back the health they had at its start
  where they have less (golden health only while its time lasts). The line of the end goes to both (`say`) and, by
  `Duels.ended`, to the other players within `HEARD` 30 units as a line of the server in the chat (`PlayerLink`).
- The event `duel` [challenges, [other, name, seconds to the first blow, seconds left, the other's health and
  most], challenged] on each change and every second of a duel → `game.duel` (`src/client/game/duel.gd`, its
  clock `Duel.now`, a shot sets its own); `duel_over` ["won" | "lost" | "draw" | "off"] (`Duels.over`) to each
  duellist at the end. `Duels.fought` tells of a duel of two people fought to its end (the card «Duel»), never of
  one broken off or with a bot.
- A duel with a bot («Testing → Player → Duel with a bot», the user's picks 2026-12-27): `duel_bot` [level 0–2]
  (SPARING; only for one who may cheat, `Requests.may_cheat`, and while `Rules.duels` is on) → `DuelBots.call_rival`
  (`src/server/duel_bots.gd`, `Session.duel_bots`, stepped before the duels; `MOST` 4 at a time). The bot
  (`src/server/duel_bot.gd`) is a `Player` of the session with no socket, its number from `FIRST_ID` up, so the
  others see it as any player; it comes up some 7 cells away, challenged and accepted at once, and leaves `STAYS`
  3 s after the end with what it shot. Its health and blows are a player's; `LEVELS` (Novice, Fighter, Master) differ in
  what it sees late, aims, dodges, answers and backs off by. Its weapon is of a random kind, as strong as the best in
  the player's bag (fists with none); an archer draws a blade close by; it bandages itself once. A fall kills it with
  no sack or cross. A win gives a little Hunting up to level 4 (`WIN`, `WIN_UNTIL`). Its name goes over the net as a key
  (`Duels.BOTS`), put into the player's language by the client. The wins by level are the device's own
  (settings `duel_bot_won`, `duel_bot_fought`). A pause of the game is not counted into the duel (`Duels.wait_out`).
- On the screen (`src/client/ui/people/duel_bar.gd`, the user's picks 2026-12-22, as in a fighting game): a band across
  the top (at most `BAND_MOST` 440 UI px), the HUD's top row moving down under it while it shows
  (`HudLayout._place_top`, `DuelBar.band_height`). While it shows the HUD takes a duel's look
  (`HudLayout.set_dueling`): the state panel (the bars say the health), the minimap, the level buttons, the camera
  cross and the photo button hide (the top row with the bag, the chat and the menu stays); the hotbar shows both
  hands, even on a phone held upright, and in place of the bag's first row only the bag's weapons (`Tools.weapon`)
  (with none, the tools that may fight) and medicine (it heals and is neither food nor drink: bandages, poultices), each once with how many there are
  (`Hud.duel_items`; a tap or a number key takes it into the hand in use, `Controls.select_slot`; nothing from the
  bag is let go on them), on a screen held upright as many as fit across it with no arrows, the shield and the medicine
  before the last weapons (`HudLayout._duel_most`); the clock and the bag's weight hide (the user's ask 2026-12-29); the action
  button only strikes, at the air where nobody is in reach, and works nothing (`WorldActions.duel_blow`; a bow, a sling and a
  spear shoot as ever, medicine binds); the hotbar's bottom edge, the bar between its hands and things and the action button are
  burgundy (`UiStyle.DUEL_LOOK`, gold letters); the build and farming modes are left. A duel's lesser parts share
  its burgundy and gold (`UiStyle.DUEL`, `DUEL_GOLD`; the user's pick 2026-12-22): the time's plate, the names,
  «Сдаться», «Вызвать на дуэль» and the challenge's «Принять» (`UiStyle.duel`, `Kit.duel_button`). The band: two long health
  bars, the player's on the left and the other's on the right, mirrored, their ends at the time slanted, emptying towards the middle; the
  names under them, gold; the time left large, gold on a burgundy plate between them (the plate blinking red,
  the digits white, in the last 10 s), a see-through burgundy «Сдаться» with gold letters (`Kit.glass_button`
  tinted) under it. A hit shakes and flashes a bar, the health lost stays pale `HOLD` 0.45 s and
  runs down; under a quarter the bar turns burgundy and throbs. «3», «2», «1» spring out in the middle of the screen
  (from 2.6× to their size, past it and back, fading at the end of their second), then «Бой!» with a shake; at
  the end «Победа!», «Поражение» or «Ничья» for `END_SHOWN` 2.2 s, the band held still and the beaten one's bar
  empty. Sounds (`tools/make_sounds.gd`, sounds/ui): `duel_count` a big drum for each number, `duel_fight` a
  drum and a gong, `duel_won` a short rising call, `duel_lost` two falling notes (a draw too). The switch
  «Дуэли» on «Fights» of the server window (`Rules.duels`, `[rules] duels` in `server.cfg`, on by default).
  Shots `duel-ask`, `duel-count`, `duel-fight`, `duel-hurry`, `duel-host-settings`, `team-person`, and the films `duel-film` and
  `duel-film-lost` (run with `--fixed-fps 20`: the countdown, blows each way and «Победа!» or «Поражение», a
  frame each 1/20 s of the duel's clock). Test: `save_test` `_run_duel_hud`.

**How it is built (the host's journal of fights, queues 2щ item 5 and 2э item 4, decisions 243 and 244)**
- `src/shared/game/people/fight_log.gd` (`Session.fight_log`, `FightLog`) listens to `Fights`: `hit` (a blow or a shot met a player,
  with the weapon's id, "" a bare hand; never in a duel) and `missed`. A miss is one at a player whom the one striking may
  hit (`ActionsFight._note_missed`): a shot that met nobody, going past them (`Fights.on_line` with `SHOT_GRACE`), or a
  press with a weapon in hand (`miss`) while the one pressing is in a fight (the tag) and can swing, and the other stands
  before them at most `MISS_BY` 1 unit out of a blow's reach. A swing at the air, a beast or a target is none.
- A death (`fell`, from `Session.step_players`) is told as a kill by the last player whose blow met the dead one, if they
  have played no longer than a fight's tag since (`Fights.tag_time`); what they died of when it was not the blow itself (a
  fall, fire, water, a beast: `cause`) stands beside the weapon. Deaths of one player by another go on in a row (`n`, since
  `from`) until the dead one kills the killer, somebody else kills them, or `ROW_TIME` 24 h pass.
- `deaths`, the last `KEPT` 200: when, who, whom, the weapon, the cause, the cell, whose land, which in a row. `counts`, a
  line for each of the `PLAYERS` 200 seen last: `killed`, `died`, `hit`, `missed`; `steps`, the steps refused
  (`Player.refused_moves`), and `pace`, the requests that came too fast; `work` and `time`, the seconds of the server's work
  their requests took and of their being in the world (`Server._note_fighters` adds these and the steps every `NOTED_EVERY`
  5 s). The numbers hint where to look and prove nothing: nothing is done to anyone by them
  ([ANTI_CHEAT.md](../../security/ANTI_CHEAT.md)).
- Two parts of a server's `world.json`, `kills` and `fighters` (`Session.SERVER_PARTS`): the counts change at every save, the
  deaths seldom, and each part is made into text only when it changed.
- Only the host sees it: the tab «Fights» of the running server's window (`src/client/ui/server/fights_page.gd`, `FightsPage`,
  [screens.md](../ui/screens.md)) and the commands `kills [who]` and `stats [who]`
  ([COMMAND_PERMISSIONS.md](../../security/COMMAND_PERMISSIONS.md)). No event carries it to a player's game.
  Shot `host-fights`.

**How it is built (Т6: abandoned land)**
- `Territory.time` — the seconds the world has worked (the server's ticks: `Session.step_things` passes `step`
  and seconds), stored with the land. A claim has `seen` — when someone of the owner's team last stood on it
  (`step`: a live player, `with`), `stage` — the passed steps of decay, `weak` — how much the guard weakened.
  Nobody for `territory_abandon_hours` (72 h) — the first step, then one each `territory_decay_hours` (24 h)
  (`_decay`). How decay comes — `Rules.territory_decay`: `rights` (the others may do more: `DECAY_MASKS` by
  `weak` — step 1: walk, open doors and chests; step 2: also build and break, gather the harvest, touch and
  hit beasts; hitting players — still as the owner decided), `radius` (the claim lets go of far plots: those
  within 2/3, then 1/2 of its span stay, and the ones cut off from the centre), `both` (by default: both). At
  the step `DECAY_STAGES` (3) the claim goes with all its plots — no-man's land; the post stays, anyone can
  take it (a press on it: «A boundary post without land…»). If someone of the team stood on the claim — the
  guard returns at once (the caption «The territory is under guard again»), the lost plots are painted anew.
- A home is guarded longer (backlog 2ю item 8, decision 245: a server that runs all day opened a house to strangers in
  three days without its owners and had it nobody's in five). A player's home is the claim, theirs or of their team, with
  the last bed they set down (`Territory.find_homes`, once in `HOMES_EVERY` 1 s over `Placed.beds`: any `bedding` but a
  tent, as for coming back to life; a campfire makes none; a bed off their land is passed over, so a night in the woods
  takes no home away). It is guarded `home_hours`: as any claim at first and a day of the world's running more for each
  whole game day they lived (`played`), up to `Rules.territory_home_days` (14; 0 — no longer than the rest). A team's
  claim may be home to several, the longest guard holds (`guarded_for`, by which `step` counts the neglect). A claim
  that is a home no more (its bed carried off or set down elsewhere, its owner out of the team) keeps what was left of
  its guard, the usual time at most: `seen` moves by the difference, else it would fall apart at once while they are
  away. Only if one of them stood in it since it became a home (`claim.moved_in`): a bed taken up and set down where it
  stood makes the land with the one before it a home for a second, which is no visit there. `claim.homes` is not saved:
  the first step of a world just read finds it before any claim decays. The days are those of the server's running, so
  with three hours a day three of them last most of a month; the tab «Land» says so.
- The numbers are in `Rules`; on a server they are set by the section `[rules]` in `server.cfg`
  (`Config.rules`). To the client `weak` comes as the seventh field of `claims`; `allowed` on the copy takes it
  into account, so the caption at entering («Territory «…» is abandoned: one may …») and the «Land» tab («The
  land is abandoned…») show what has become allowed.

**How it is built (buildings outside the land decay, stage 2 item 5, decision 186; the user's picks of
2026-11-19: 1А 2Б 3В 4Б 5А 6А 7Б 8А 9А)**
- `src/shared/game/placed/decay.gd` — `Session.decay`, a step of `Session.step_things` (game days and seconds). The
  world is tended by chunks: an edited chunk within `TEND_REACH` (16) cells of a live player, or holding a
  square of any claim (weakened too), is tended now (`tended`, the day of `Decay.time`, the game days the world
  ran with decay on); a claim gone to no-man's land leaves its chunks to decay from then. In a chunk left
  alone a built cell (not WILD: placed by a player) of a material with `decay` (its YAML field: wattle 2, planks
  and log wall 1, cut stone and brick 0.5; 0 — the ground, trees, ores — never) goes a stage further each
  `Rules.building_decay_days` (10) / `decay` game days: first it cracks (`WorldData.cracks`: chunk → {cell →
  material | crack step << 16}; the signal `cracks_changed`), the crack taking a step more each third of a stage
  (`thirds`, `_crack_further`: one hairline crack, two, three; `WorldData.CRACK_STEPS`, decision 3А of
  2026-12-22), then at the next whole stage it falls to a ruin, as long after as before the steps. A road laid into the natural ground with `decay` (a boardwalk, 0.5; decision 210) cracks the same way and then rots into earth in its slope (`_rot_road`, the top natural cell of each column); paving never decays. A player coming back stops the
  clock (`passed` = 0), the cracks stay. A cell set anew (`WorldData.set_cell`) loses its crack. Every
  `LOOK_EVERY` (2 s) it looks at `CHUNKS_PER_LOOK` (32) edited chunks for one due, and works it through
  `SCAN_COLUMNS` (32) columns a step (the built cells of a column by the masks `air`, `water`, `wild`); a chunk
  with nothing that decays is `bare` until a player is near again. Edited chunks stay in memory however far,
  so far buildings decay too; a stopped server decays nothing.
- The cracks shown (PR 2): `PlayerLink` sends `Protocol.CRACKS` — over a socket [chunk, flat x, y, z, step…
  (`WorldData.cracks_of`, `take_cracks`), the build days (`built_of`, below)] after the chunk itself and when the
  cracks change, over the loop only [chunk]; `Mirror` takes them and draws the chunk again (a chunk sent anew
  starts whole). `ChunkMesher` gives a cracked cell's faces the vertex colour `cracked_color` (red 1, green
  `CRACKED_GREEN` 0.35 / 0.5 / 0.65 by the step) and never merges them into plain rows or rounded edges;
  `world.gdshader` (`crack_mark`, `count` the step) keeps the tile's colours and draws on each face a crack down
  from its top edge, 4–8 texels, then a shorter one from its left, then one up from its bottom, by a hash of the
  cell and face. Its marks of wear grow too, more with each step (`wear_mark`, `age` 0.7 / 0.85 / 1).
- Wear with age (decisions 1А, 2В, 4А of 2026-12-22): `WorldData.set_cell` keeps the game day (`build_day`: the
  session's `Clock.day`, set in `Session.step_clock`; a client's copy over a socket its own, `ChunkStreamer.age_built`)
  for a built cell of a material that decays or wears (`Mat.ages`) in `WorldData.built` (chunk → {cell → day}); a
  cell changed to anything else loses it. Saved in `decay.built` ([day, x, y, z, …] per day), sent in `CRACKS`
  (`built_of`: one int a cell, day from bit 15). `WorldData.wear_step` = the days since / `WEAR_DAYS` (60) in
  `WEAR_STEPS` (8) steps; a cell of no known day (an old save, the generator's) is `OLD_WEAR` (2: slightly worn).
  The mesher puts the step into the alpha of the built faces (`ChunkMesher.wear_alpha`: 1 − step / 16; a plain built
  top's key carries it from bit `PLAIN_WEAR_SHIFT`, so only tops of one step merge); the shader takes `worn` 0..1 and
  draws `wear_mark` at `age` = worn × 1.5 − 0.5 (new: hardly a mark; marks grow more and deeper past 0) plus a
  greyer, darker weathering, and the hairline cracks of wear more often (roads, not built: age 0 as before). The
  client looks once a game day for chunks with a cell gone a step further (`age_built`, `WEAR_LOOKS` cells a frame)
  and draws them again. Shots `aging-brick`, `-planks`, `-stone`, `-roof` (`places.aging`: 0, 15, 30, 45, 60 days,
  no day, crack steps 1–3). Things set down grow old by the same steps ([marks.md](../rendering/marks.md), «Things set
  down»); neither age changes anything but the look. A cracked cell breaks in
  `CRACKED_SWING` (half) the time (`WorldActions.cell_swing`: digging, the blueprint's removal). Shot `decay-cracks`
  (`places.crack_near`: every other built cell near the walls of every material).
- Ruins (PR 3, decision 5А): a cracked cell owed a stage more falls (to air, its material lost; `actions.cell_changed`
  tells the clients) when nothing built that decays stands on it and it does not stand on solid ground that does
  not decay; a column is worked from the top down and a cell under one falling now falls too with a stage more
  for each (`run`), so a long neglect takes the rows it owes at once. A wall loses a row a stage from the top, a
  roof over air falls, the lowest row stays cracked: the ruin. A cracked cell dug gives its item only
  `CRACKED_YIELD` (half) of the time (`ActionsDig.dig`). The simple things (`Decay.decays_thing`: fences, doors,
  ladders, hatches, furniture; not chests, stations, fires, signs, crosses) of a chunk go `THING_PACE` (as wood)
  and fall apart at `THING_STAGES` (2; `Placed.fall_apart`, `Decay.worn` saved). What fell goes out as
  `Decay.crumbled` → `Protocol.CRUMBLED` [cells, materials (-1 a thing)] to the players whose screen reaches it;
  `Props.crumbled` raises dust and bits of the material, a knock of its `hit` sound and a thud, felt near.
  Shot `decay-ruins` (`places.age_near`: the walls left 2.5 game days a stage).
- Repair (decision 6A): a cracked block tapped in build mode (`BuildMode.start_stroke`, not erasing) is mended
  free with a swing of the tool in the hand: `Controls.mend` → `Protocol.MEND` [cell] (paced, `Requests.PACED`)
  → `Decay.mend` (cracked, within `Tools.PLACE_REACH`, the right «build»; `WorldData.mend`, `cracks_changed`
  false → `Protocol.CRACKS`). A fallen block is built again by the blueprint at its full price.
- Switches: `Rules.building_decay` (the server: `[rules]` of `server.cfg`) and the world's own `Decay.on`,
  set by the row «Building decay» of «New world» (`Settings` `world_decay`, `WorldSetup`), kept in
  `world.json` as `decay` (`to_dict` / `from_dict`: `on`, `time`, `tended`, `cracked`, `crack_steps` (none: step 1), `worn`, `built`); a world saved before it
  decays, its clock starting at the first load. The demo world never does (`DemoLand.decays`: a new one starts
  with `Decay.on` off, `Session.from_saved`).
- Settings: the server window's tab «Settings» (`HostScreen`, section «Abandoned») has the switch «Building decay»
  and «Building decay step» (`building_decay_days`: 3, 5, 10, 20, 40 game days). The playtest page («Testing», next to
  «Flow of time») sets «Building decay step» to the world's own, 1 or 0.1 game days (`Settings.DECAY_DAYS`, saved with
  the test switches; on a server the cheat `decay_days`, clamped to `Cheats.LEAST_DECAY_DAYS`, 0 gives the
  server's own back).

## Shields

`src/shared/game/people/guards.gd` (`Guards`, backlog 2ав.3; the user's picks of 2026-12-27). `Protocol.GUARD` [on] raises the shield in
either hand (`Character.guard`, not saved). Up for `RAISE` seconds, it takes its item's `guard` share of what comes from before
the body (`COVERS`, about 66° to each side of the way faced): a player's blow or shot (`Fights.strike`, in a duel before
`Duels.blow` counts it) and a beast's bite (`_land_bite` of `wildlife_strikes.gd`), and as much of the knock. Wicker takes 30 %, wooden 40,
copper 50, bronze 55, iron 65, steel 75. Each blow costs `Vitals.COSTS.block` strength and a stroke of wear; without the strength
it goes down and the blow lands whole. With one up the walk is half as fast (`Character.guard_pace`, on both sides) and `Requests`
refuses the work of the hands (`PACED`, `HANDS`); it goes down by itself out of the hand, asleep, swimming, riding or carrying
(`Guards.able`, `step`). `BLOCKED` tells the player and those who see them of a blow it met (sparks, `guard_sound`), the flag
`GUARDING` of `PEOPLE` that it is up. Bees, wasps, fire and falls are not its business. Tests: `shield_test`, `security_test`.
