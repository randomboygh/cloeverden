# Teams and land (Т1–Т2)

Part of [Teams and territory](../territory.md). Teams, the boundary post and plots.

**How it is built (Т1)**
- `src/shared/game/people/teams.gd` — the world's teams: a player has no more than one; one enters a team by an
  invitation of its member (`invite` → `accept`, an invitation waits `INVITE_TIME` 120 s, `decline` — a
  refusal); a player without a team who called another makes a team when the other agrees and becomes the
  senior (`lead`), the name — «Team <name>». Only the senior excludes (`kick`), they also rename (`rename`, up
  to `NAME_MAX` 24 characters); if the senior left, the one who has been in the team longer becomes the
  senior; a team of one falls apart. Players are named by a number on the server (`Player.id`) and the last
  name (`names`, `seen` at login), so the list shows those who are not online too. `together(a, b)`,
  `team_of(id)`, `view(id)` — what a player sees. The signals `changed(ids)` (whose team changed) and
  `invited(to, from, name)`. Stored in the server's `world.json` (`to_dict` / `from_dict`, `ServerStore`,
  `server_main.gd`); the session holds `Session.teams`.
- The protocol (`src/shared/net/protocol.gd`): the requests `team_invite` [number] (any player alive in the
  world, however far, since queue 2ж item 3; one who takes invitations only from those near — `Teams.near_only`,
  the request `team_near_only` [on] — only within `Requests.TEAM_REACH` 30 units; after a refusal the same one
  may not ask again for `Teams.DECLINE_WAIT` 60 s; both requests are in `Requests.SPARING`), `team_accept`
  [number], `team_decline` [number, 0 — all], `team_leave` [], `team_kick` [number], `team_name` [name],
  `team_chat` [string]; the events `team` [`view`], `invites` [[[number, name]…], [[to whom, seconds left]…],
  near only] (received and sent by oneself, `Teams.sent_of`; `PlayerLink` sends at login and when it changes,
  the sent ones — to the caller too) and `roster` [[[number, name, in a team, may be invited from here, days,
  skills, squares]…]] — every other player in the world (`PlayerLink.roster_now`, checked with `mates`, sent
  when it changes; the last three are `PlayerLink.stats_of`: whole game days lived `Territory.played`, the sum of
  skill levels `Territory.skilled`, the squares of one's own claims `Territory.held_by`, queue 2ж item 4). In
  `team` each member is [number, name, seconds away (-1: in the world), days, skills, squares]
  (`PlayerLink.team_view`; the time one left is `Teams.last`, set by `Teams.gone` when the link leaves and kept in
  the save; `team` is sent again whenever `roster` changes); in the `people` record the last field is «in my team», in `heard` the fourth is «said to the team».
  The server gives a line to the team to all its members in the world, wherever they are
  (`Server._on_team_chat`).
- The client: `src/client/game/team.gd` (`game.team`: the team and invitations from the server, requests), a
  press on another player (`Others.person_at` by the gaze's ray, `Controls.tap`) opens the menu
  `src/client/ui/people/person_menu.gd` («Invite to the team», for the senior — «Exclude from the team»; «Follow»: the body walks after them, [../interaction/work-lock.md](../interaction/work-lock.md)); an arrived
  invitation comes as a card of the asks over the game (`src/client/ui/people/ask_list.gd`, [hud.md](../ui/hud.md)) with
  «Decline» / «Accept» in the team's green. On a server — the fourth tab «Team»
  of the inventory window: `src/client/ui/people/team_page.gd` (`Hud.open_team`, `InventoryWindow`; no title: the
  invitations, the strip «Your team» with the roster, the senior and «Leave the team», the strip «Players on
  the server» with everyone else in the world and «Invite» / «waiting for an answer» / «in a team» / «only near»;
  a member's row says where they are — «online · 38 m, NE» from `mates`, «waiting to come back» when dead,
  «offline · 2 h ago» (`TeamPage.where`, `Team.away_of`) — and under every row a muted line «12 days · skills 34 ·
  land 8» (`TeamPage.stats_text`, `Team.stats_of`), also in the person's menu and the card of an invitation;
  those invited who left still waiting; whom one takes invitations from is the setting «Invitations» of the tab
  «Game», `invites_near_only`, which `Team.sync_near_only` tells the server on joining and when it changes), in single
  player it is absent. The names of one's own above their heads and their lines in the chat — in the colour
  `UiStyle.TEAM`; in the chat the button «Nearby» / «Team».
- A player hidden (queue 2щ item 5, decision 243; the user's pick 2026-12-23): the row «Hide» of their menu
  (`PersonMenu`) or the small one at the end of their row on the tab «Team» (`TeamPage._with_hide`, `toggle_hidden`) →
  `src/client/game/hidden.gd` (`game.hidden`, `Hidden`). Not shown any more: their lines of the chat, to the team too
  (`Mirror`, the event `heard`; those already in the box go), and the balloon over their head, the gestures they make at
  others with the whistle's sound (`Hidden.gesture`; what the body does for itself shows: sitting, sneezing, thinking, playing), their
  calls «Сюда» (`called`) and what they ask: invitations, trades, duels, to be carried (`AskList._seen`), which wait unanswered until
  their time is up. Their figure, name, blows and marks on the map show as ever, so hiding gives nobody an edge; the name
  is paler with a crossed-out line of chat before it (`Others.HUSHED`, the icon `hidden`). All of it is done by the player's
  own game: the server and the one hidden are told nothing. Kept in `user://servers.cfg`, section `hidden`, by the world
  (`ServerLink.map_name`: whatever the server's address) and the player's number, the last `ServerList.HIDDEN` 100 of a
  world. The hidden ones who are not in the world stand after the others on the tab, to be shown again. Tests
  `hidden_test`, `server_test` `_run_hidden`; shot `team-person-hidden`.
- One player on another's back (the user's ask of 2026-12-23, picks 2026-12-26; protocol 36): the row «Take on your back» of
  the player's menu (`PersonMenu`). `src/shared/game/people/carries.gd` (`Session.carries`) decides: from within `REACH` 3 units one of
  the player's own team is taken up at once, anybody else is asked (`carry_ask`, a card of `AskList` for `ASK_TIME` 30 s;
  after a «no» not again for `DECLINE_WAIT` 20 s, after getting off `OFF_WAIT` 3 s).
  - The carrier walks at `Character.carry_pace`: 0.55 of the pace, with the skill «Load» up to 0.85 (it grows by it), on top
    of the load's; they may jump. The hands of both are busy: `Requests` refuses what is `PACED` or in `HANDS`; what is
    in `PARTS` (a vessel, a bed and the like) parts them first.
  - The one carried is where the carrier is: `Carries.step` → `Character.carry_to` every step, and the claims of place in their
    `input` are not taken (`src/server/player.gd`), so a changed game cannot use it to get anywhere.
  - It ends by the carrier's action button («Put down»), by a step or a jump of the one carried (`carry_down`), and by itself when
    either swims, dies, sleeps, sits in a vessel, duels, leaves, or a leap parts them by over `PARTED` 4 units. Not saved.
  - The client: `src/client/game/carry.gd` (`game.carry`); the figure carried has a `mount` (`src/client/view/figures/player.gd` `ride`,
    `RIDE_UP`, `RIDE_BACK`): it stands with still legs and goes up and down by a pixel with the carrier's steps (`RIDE_BOB`, the
    user's ask; no drawings of its own). Others see it by the last field of `people` (`Others._seat_riders`). Tests `carries_test`,
    `security_test` `_test_requests_carry`, `server_test` `_run_carry`.
- Teammates on the map: the event `mates` [[[number, name, column]…], [[number, name, column]…]] — all live members of the player's team
  in the world, however far they are (`PlayerLink.mates_now`; at login and when someone moved to another
  column, over a socket no more often than `Server.MATES_EVERY` 0.5 s; outside a team — []). The client holds
  them in `Team.mates` (`mates_changed`), the minimap and the map (`Minimap.draw_mates`) draw a round dot of
  the colour `UiStyle.TEAM`, in a light ring and a dark outline, beyond the edge — at the edge in their
  direction; on the big map the name is under the dot. The second list is the sacks of the teammates' deaths
  (their `Character.sacks`, of those in the world): `Team.sacks`, drawn by `Minimap.draw_mate_sacks` as a dot (the
  minimap) or the sack's picture with the name (the map) in a frame of the team's colour. A sack someone else
  takes whole is forgotten by its owner too (`ActionsGather._take` over `people`).
- The team's marks (queue 2ж item 5, protocol 9). A call «Сюда»: the request `call_here` [column] —
  `Teams.call_here`, only in a team, not within `CALL_GAP` 2 s of the player's last (a new call takes the place of
  the last on the clients); `Teams.called` → `PlayerLink._on_called` tells `called` [caller, name, column,
  `CALL_TIME` 30 s] to each member within `CALL_REACH` 128 units (64 m) of the column or of the caller, the caller
  too (the bell is heard twice as far and kept twice as long). The client: `Team.calls` (`take_call`, `calls_now`
  drops the old), `Main.called` plays `call_here` (sounds/ui, quiet) from the spot and the edge mark; the maps draw
  `Minimap.draw_heres` (`TeamMarksDraw.HERE_MARK`, a ring of `UiStyle.TEAM` with an arrow down, waves for 2.4 s,
  the caller's name on the big map), the world `HereMarks` (the mark over `Main.call_point`, a beam, «38 м · Аня»,
  at the screen's edge when off it). Asked by a long press on the big map (`MapView.HOLD_CALL` 0.5 s, a ring fills
  under the finger), by the gesture «Указать» chosen in the wheel then a tap on the world (`Controls.pointing`,
  `call_at`), and on a PC by the middle mouse button out of the build mode. Without a team: «Сначала вступите в
  команду». Markers shown to the team: the switch «Видна команде» in a marker's window (in a team) sets
  `Markers.shared`; `Team.sync_marks` sends the whole list (`marks_share`, `SHARE_WAIT` 1 s after the last change,
  again on joining and on coming into a team); `Teams.share` cleans it (`clean_mark`, `SHARED_MAX` 64) and keeps it
  in the save (`teams.shared`), shown to the team while the player is in one, also while away; `team_marks`
  (`Teams.shared_for`, checked as often as `mates`) → `Team.marks`, drawn by `Minimap.draw_team_markers` as the
  owner's pin with a square of the team's colour on its corner and «name · owner» under it (own shared markers get
  the corner too).
- The explored map shared with a teammate near (backlog 2к item 7, protocol 10): while a teammate stands within
  `Teams.MAP_REACH` (6 world units, 12 cells; the client checks `Team.mates` a cell inside it), the client's
  `src/client/ui/map/map_share.gd` (`MapShare`, made by `Hud`) passes them its map a piece at a time (`Minimap.PIECE` 8×8
  chunks, 64×64 pixels, zstd): `map_piece` [teammate, piece, bytes] → `Teams.pass_map` (one team, `MAP_PIECE_MOST`
  20 KB, a budget of `MAP_RATE` 48 KB/s up to `MAP_BURST`; the server checks the distance) → `map_passed` →
  `PlayerLink._on_map_passed` → the event `map_piece` [passer, piece, bytes] to that teammate only; the server only
  passes the bytes on. The pieces nearest to the player go first (`MapShare.order`, looked at every 5 s, made again when the player stands in
  another piece or a region was added), at most `SEND_BYTES` a step of 0.25 s; a piece goes to the same teammate again only
  once painted since (`Minimap.stamps`, `bump`); a refused one is passed again. Every player's game keeps its map
  (`MapKeeper`, [../saving.md](../saving.md)), so what a teammate was passed is remembered from visit to visit with the
  player's own (`MapShare.to_dict`, `MATES_MOST` 32 teammates) and does not go anew at each; all of it goes once more after
  `REMEMBER` 7 days, in case the teammate's game lost its map.
  A piece that comes (`MapShare.take`, sizes checked, the decompressed size fixed; once the map holds `REGIONS_MOST` 512
  regions, the caves' `CaveMap.TAKEN_MOST` 1024, it opens no new one: another's game sends what it likes, and a region is
  256 KB in the memory, opened at every start) is laid under the player's own map: only what they had not seen shows, marked with alpha `Minimap.PALE` and drawn paler, darker and blurred by
  `shaders/map_ground.gdshader` (`PALE_WASH`; a tent blur of `BLUR` 2 over squares of `BLOCK` 2 map pixels, 25 reads
  only there; the user's picks 2026-12-21) until their own chunk paints it opaque,
  kept in the save and passed on pale; once a teammate's pieces stop for 4 s, the toast «Карта дополнена: Боря» (`[map_added_by]`).
  Shots `team-map-before`, `team-map-shared` (shot key `mate_map`). The map of the caves (`CaveMap`, backlog 2к
  item 9) goes the same way, its pieces `Vector3i(x, band, z)` of `CaveMap.PIECE_PX` 64 cells (16 KB raw, always under
  `MAP_PIECE_MOST`) among the land's by where they lie, stamped by `CaveMap.stamps`; the server takes a band 0..15
  only; `CaveMap.take` lays a cave's pixels (alpha codes, never the land's) only where the player saw nothing of that
  band, as they are (not pale). The deposits seen (`Deposits`, queue 2аг) go so too, in pieces of the band `Deposits.PIECE_BAND` 15,
  where no cave's map reaches: a list of [item, cell], each checked (`take_piece`), stamped by `Deposits.stamps`. An older game ignores such a piece and an older server refuses it, so the protocol
  stays 11.
- Trading between two players (queue 2ж item 7, protocol 11), any two, in a team or not. `src/shared/game/people/trades.gd`
  (`Session.trades`, stepped in `Session.step_players`, `forget` on leaving): `trade_ask` [id] — the other alive within
  `REACH` 12 units, neither trading, not turned down by them in the last `DECLINE_WAIT` 20 s (spared, `Requests.SPARING`);
  the asking waits `ASK_TIME` 30 s; `trade_answer` [id, yes] starts the trade (both players' other askings go). An
  offer names slots of the player's own bag, `trade_put` [slot, count] (count clamped to the stack, 0 takes it back,
  at most `MOST` 8 stacks): nothing leaves a bag before the swap, so a broken trade loses nothing. Each entry keeps
  the stack's key (`_key_of`: the thing, quality, words or dye, a copy of what a chest or a bag holds, a tool's wear;
  food going off changes nothing); every step `_check` drops an entry whose slot no longer holds it and shrinks one whose stack shrank.
  Any change of an offer takes both agreements back. `trade_ready` [on]: when both agree, `swap` checks the offers
  again, tries the swap on copies of both bags (`_copy`: slots and busy slots) and only then on the bags; a bag
  without room stops it with nothing moved (both told «no room», agreements taken back). `trade_cancel` [] ends the
  trade or the player's asking; dying, leaving or parting past `SLACK` 16 units end it too. The event `trade`
  [askings waiting [[id, name]…], the trade ([] none: [other's id, name, own offer [[slot, count]…], the other's
  offer as stacks, own agreement, the other's]), whom the player asked] (`Trades.view`, `PlayerLink._on_trade`).
  The client: `src/client/game/trade.gd` (`game.trade`); the person menu's «Обменяться» and the asking's card among
  the asks over the game with «Отказаться» / «Принять» (`AskList`); `src/client/ui/people/trade_window.gd` (opened and
  closed by `Hud._on_trade`): «Вы даёте» and «Боря даёт» rows of 8 cells with «согласен» in green on the strip,
  the bag under them (a tap offers the whole stack and picks it, an offered stack shows faint), the row «− 2 из 4
  + · Всё · Убрать» for the stack picked, «Отмена» and «Обменять» («Подождать» takes the agreement back). It stands
  still while the trade goes on, and so does all there is to tap in it: the row stays, dim, while no stack is picked, the
  hint under the bag keeps the room of the longest of its four (`_hints`), a long name is cut, and on a low screen the
  bag scrolls in what is left (`layout`). A stack tapped stays picked until the server has told of it (`_offering`).
  Tests: `session_test.gd` `_test_trades`, `security_test.gd` `_test_requests_trade`, `save_test.gd`
  `_trade_stands_still`; shots `trade-window`, `trade-agree`, `trade-ask`.

**How it is built (Т2: land)**
- Land is taken only by a thing with the flag `claims` (the boundary post, `content/tools/boundary_post/`,
  `prop: post`); campfires and stations — no. `Placed.put_from_bag` asks `Territory.can_claim` (not on
  another's land, not in a server's peaceful circle round the start, [respawn-pvp.md](respawn-pvp.md), one more claim
  is allowed, there is a free plot) and after placing — `add_claim`. Such a thing is not a station
  (`Items.is_station`). A thin post casts no shadow from the sun (`Props.THIN_PROPS`): it is thinner than a
  texel of the shadow map, it gave a wide slab.
- `src/shared/game/people/territory.gd` (`Session.territory`) — claims (`claims`: the centre — the post's cell, who
  placed it, the name) and plots of 2×2 cells (`SQUARE`, `squares`: plot → claim). A claim's plot holds all
  the levels within `territory_levels` (8) of the centre (`claim_at`). A player or their team paints plots by
  hand (`paint`): next to a plot of the claim that is already theirs, no farther than `territory_radius` (24)
  plots from the centre, not on another's nor in the peaceful circle, while the budget suffices; one can erase one's plot, except the
  central one, if the rest stay connected with the centre. The budget (`budget`): `territory_start` (64) +
  `territory_per_level` (8) for each level of all the player's skills (decision 39; `skilled` —
  `SkillSet.total`, updated by `step` from `Session.step_things`; the days lived `played` are only counted);
  for a team — the budget of the biggest member and half of each other. How many claims one may hold
  (`most_claims`, `claims_of`; decision 245: a newcomer could scatter 64 posts over the land): `Rules.territory_claims`
  (3) + one for each `territory_claim_levels` (10) levels of their skills, each player their own, a team adds nothing;
  a post on land already painted counts too. Those over the limit in a world older than it stay. A rule of 0 is no
  limit; in single player there is none (`LocalHost._init`). The post removed (`Placed.removed`) —
  the claim goes with all its plots. The numbers are in `Rules`. Stored in the server's `world.json` and in
  the single-player save (`to_dict` / `from_dict`). `from_dict` sends `claims_changed` and `squares_changed`
  again: in single player the player enters before the save is read (`SaveGame.restore_world`), and without this their
  post after re-entering looked nobody's. «Clearing the territory» on the page «Testing» → «World»
  (`Settings.clear_land` → the request `clear_land`, two presses, with the playtest switches' right `may_cheat`) — `clear_painted`: of each claim only the
  post's plot stays.
- The protocol: the request `land_paint` [plot, paint?]; the events `claims` [[[number, centre, who, name]…]]
  (the name — of the team, otherwise of the placer), `squares` [[[plot, claim (0 — nobody's)]…], all?] and
  `land` [taken, can, claims set, claims allowed (0: no limit), the hours a home of theirs is guarded, [[claim, the
  hours it is guarded, the numbers of those whose home it is]…] of their own and the team's claims]
  (`Territory.view_for`, protocol 30; the home — [respawn-pvp.md](respawn-pvp.md); nobody else is told how long a claim
  is left to itself). `PlayerLink` sends them at login and on a change; over a socket a stranger's land only with its
  chunk, `src/server/known_land.gd`.
- The client: `src/client/game/land.gd` (`game.land`: a copy of `Territory`, the counts, the guard of each claim
  (`hours_of`, `dwellers`) and the player's `home`, the marking mode `painting`, the signals `entered` on moving into
  another claim and `settled` when a bed just set down has made the land underfoot their home). `src/client/view/marks/land_view.gd` with
  `shaders/land.gdshader` draws the border lines along the plots' edges around the player (one's own land —
  `UiStyle.TEAM`, another's — red; in marking also the grid of one's own plots). Marking is turned on and off
  by a tap on one's own boundary post or its first square, but for a chest or a door there, which open
  (`Controls.marks_land`, `Land.tap_post`, `toggle_painting`; a post just
  placed turns it on itself), the HUD by the signal `painting_toggled` shows «taken/can» on the minimap; a
  press on the ground in marking (`Controls._start_paint`) paints a plot if it is not one's own, or erases
  one's own, and so — every plot over which a finger is led. On entering other land — a caption «Your
  territory», «Territory «…»: one may walk here» or «No-man's land».
