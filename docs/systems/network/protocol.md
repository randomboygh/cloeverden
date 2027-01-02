# Protocol and requests

Part of [Protocol and server](../network.md). The purpose, the protocol and the requests the server does.

**Purpose.** What the client asks of the rules goes in messages: a request `[kind, number, args]`, a reply
`[number, value]`; what one side tells the other with no reply is an event `[kind, args]`: every frame the
client says where its body is and what is in its hands (`input`), the server says what became of the character
(`you`, `vitals`, `knowledge`, `skills`, `shop`, `say`, `made`, `drops`, `teleport`, `knock`, `push`, `line`,
`flow` — the river's current under the body), of the things on cells (`props`, `prop`, `prop_gone`, `prop_lit`,
`prop_fuel`, `prop_water`, `chest`, `ball`; a thing is named by the first cell it fills, `Placed.key_at`: version 44), of the clock (`clock`) and of the animals (`animal`, `animal_gone`, `snap`, `step`). The
bytes are `var_to_bytes` with no objects. The player's character and workshop live on the server
(`src/server/player.gd`), the things, the clock and the animals — in the server's session; on the client are
their copies (`game.character`, `game.workshop`, `game.placed`, `game.clock`, `game.wildlife`), which `Mirror`
feeds and which give the views the same signals as the rules. In single player the same bytes go through a
loop in one's own process (the server inside the game), over the network — through a WebSocket to a server
from the terminal (`--server`, С3.1: login by name and key, the host's console; С3.2: the world comes from the
server as ready chunks — `chunk`, `forget`, `cells`, `drops` with a list, `taken` — the client does not
generate it (decision 153, 1А), joining by `--join ws://…`; С3.2; from the menu — the «Join» screen, С5.1);
other players on screen (`person`, `people`, `person_gone` → `src/client/view/figures/others.gd`), in the dark only those the
player's eye makes out ([server.md](server.md) «Strangers in the dark»), and the server's check of
movement (3А; С3.3); the client always plays through the protocol so that nothing works only through the loop
and the price of the protocol is measured on a phone (the `Connection` counters). С6: things are handed over
only where the player stands (a thing on a cell, a thing on the ground — within
`WorldActions.HAND_REACH` 2.5 units, a chest and all that stores things, a boat's cargo and an animal's bags too, within
`STORE_REACH` 5, both with the slack `REACH_SLACK` 1.5; a bush and a tree's trunk — within the
tool's reach + 2 cells; `WorldActions.within_hand`,
`Requests._near`), a request with a number not higher than the last is not done a second time, and the server
does the players' requests one at a time, whole — two who took one stack at once will not double it
(`tests/server_test.gd` `_trades`: simultaneous, a repeated number, a dropped link). Chat is beside: the
request `chat` [line] → the server sends `heard` [number, name, line] to all within `Server.CHAT_RANGE` 30
units of the speaker, and to the speaker too; a line with «/» is a command, only for the server's hosts
(`access.hosts`: those given `op`, and the player who made the server in the game — `ServerLink._on_welcome` →
`make_host`), the reply to it comes in the chat to him alone. The hosts online are told the server's comings and
goings by the event `noted` [line] (`Server._note`, a `Lang.line`: joined for the first time, back, lost the
connection, left, the character left the world, disconnected or banned by a host, too many messages, not let
in with the reason `Server.WHY_NOTES`), never about themselves; the HUD shows them apart (`Hud.server_note`). Teams (Т1, [territory.md](../territory.md)): the
requests `team_*`, the events `team`, `invites`, `roster` (every other player in the world, for the tab «Team»
to invite from however far; protocol version 7; with each one's days, skills and land, the members' time away in
`team` and the teammates' sacks in `mates`: version 8; a call «Сюда» `call_here` → `called` and the markers
shown to the team `marks_share` → `team_marks`: version 9; a piece of the explored map to a teammate near `map_piece`
→ the event `map_piece` to that teammate: version 10; trading `trade_ask`, `trade_answer`, `trade_put`,
`trade_ready`, `trade_cancel` → `trade`: version 11; a weapon drawn `draw` [bool] (SPARING) and shot `shoot`
[point aimed at] (PACED), the time between them the draw the server counts: version 12; a shield held up `guard` [bool] → `blocked`, flag `GUARDING` 256: version 40, [territory/teams-land.md](../territory/teams-land.md); a dash `dash` [the way over the ground], and the events `howl` [id, place, whether at this player] and `spitted` [id, where the spear's holder stands]: version 41, [wildlife/strikes.md](../wildlife/strikes.md); `warned` [a tame bird's id, and to its owner alone the beast's id, kind and place]: version 43, [wildlife/companions.md](../wildlife/companions.md); a hurt `hurt` [whom, 0 the player's own, where from, points, by what, whether it killed], whether a beast is after this player at the end of a `snap` entry, and true after the id in `animal_gone` for one swallowed or carried off: version 64, [rendering/camera-effects.md](../rendering/camera-effects.md); duels
`duel_ask`, `duel_answer`, `duel_yield` (and `duel_bot` [level], a bot called by one who may cheat) → `duel`, `duel_over`: version 14, [territory/respawn-pvp.md](../territory/respawn-pvp.md); whether the
player may cheat on the server, `cheats_may` [may, the setting, the clock's own pace]: version 15, [testing.md](testing.md)); the rare phenomena that run,
`phenomena` [[[id, the share of the season it began at], …]], to one who comes in and at each change: version 18,
`whale` (a whale's course: [whales.md](../whales.md), version 55), [phenomena.md](../phenomena.md) (of one that fell from the sky [id, the day, x, z of the middle of its circle], and `meteor` [where, whether
that is the place itself] as it flies over: came right after version 32), the eclipse in the clock's snapshot (`Clock.eclipse_at`): version 33; the album of collectible cards, `album_make`, `album_wild`, `album_take`, `album_put` → `album`: version 25,
[cards.md](../cards.md); the things of the collections got, `finds` [[item, its size, whether its card is new to them], …], and a thing taken off a case or
a trophy board, `pin_tap` [cell, place]: came right after version 32, [cards.md](../cards.md) «Collections»; a tool made keen with a whetstone, `sharpen` [the bag's cell]: came right after version 30,
[crafting/workshop.md](../crafting/workshop.md); `knowledge` with only the parts of it that changed: version 34; a player on another's back, `carry_ask` [number], `carry_answer` [number, yes],
`carry_down` → `carry` [the askings, who carries me, their name, whom I carry], and in `people` the number of the one who carries them: version 36,
[territory/teams-land.md](../territory/teams-land.md); a horse ridden, `ride_off` → `ride`, its bags in `pack`, what it wears in `tame`, whom others
ride in `people`: version 38, whether they drive it from its cart: version 42, [wildlife/riding.md](../wildlife/riding.md); what lies in a station's slots told as the raw thing with what becomes of it (`works` of a
store in `prop`), and `work_turn` [cell, slot, recipe id]: version 27, [crafting/station-loads.md](../crafting/station-loads.md); a pot of any products
put on a fire, `pot_cook` [cell, [item ids]]: version 46, [crafting/own-dish.md](../crafting/own-dish.md); draughts and chess, `board_begin` [cell, place, game, minutes, side, bot or -1],
`board_join` [cell, place], `board_move` [cell, place, number, move], `board_say` [cell, place, word], and `parties` of a thing in `prop`: version 48,
[crafting/board-games.md](../crafting/board-games.md); what is drawn in chalk, `sketch` [way, cells, points] →
`sketched` [chunk, bytes], with the chunk too: version 49, [crafting/drawings.md](../crafting/drawings.md); a picture of the photo mode put on a canvas,
`photo_print` [the bag's cell, picture text]: version 50, [crafting/placed.md](../crafting/placed.md);
a carved pole's beasts or a statue's, `carve` [cell, text]: version 52, [crafting/placed.md](../crafting/placed.md); a zip line, `zip_tap` [post], `zip_off`, `zip_take` [post] → `zip` [[where my rope is tied], [from, to, cells gone]], in
`people` the flag `ZIPPING`: version 53, [crafting/zip-lines.md](../crafting/zip-lines.md); cards, `card_begin` [cell, place, game, rule, seconds, chips], `card_join` [cell, place, chips],
`card_act` [cell, place, change seen, word, card, card on the table], `card_hand` [cell, place] → [number, own cards], `card_bot` [cell, place] (a bot called by one who may cheat): version 54,
[crafting/card-games.md](../crafting/card-games.md);
a music box on a table, `music_box_wind` [cell, place, on], `music_box_put` [cell, place, the number of a melody of mine],
`music_box_join` [cell, place], and `tunes` of a thing in `prop`: version 56, [crafting/music-box.md](../crafting/music-box.md);
who another player is in the dark, `person` [[number, name, what is worn, in my team, looks,
dyes, why they do not look at the game, since when, the number they were told under till now], …] with no name and a number
made up for a shape, and where the music of one not seen plays, `music_at` [number, place]: version 20,
[server.md](server.md) «Strangers in the dark»; the start of the world in the welcome (`start`), the seconds of the
protection after a death in `fight` and the flag `SAFE` of `people`, told of those with a name only: version 26,
[territory/respawn-pvp.md](../territory/respawn-pvp.md)), a line to the team (`team_chat`) — to all its members in the
world; in `heard` the fourth field is «said to the team», in `person` the fourth is «in my team». Land (Т2, Т3):
the requests `land_paint`, `land_rights`, `land_color`, the events `claims`, `squares`, `land`. PvP (Т5): the
request `fight_brave`, the event `fight`. AI debugging (decision 184): the request `ai_debug` [on] — only with
`Requests.may_debug` (single player — `LocalHost.join`; on a server one who may cheat there, `Server` sets it before
every message by `may_cheat`: taken away, even a switched-on debug goes), the event `minds`
(`Wildlife.mind`) once per 0.25 s. An author's own mod (stage 2 item 3, step 7): the request `mod_put` [mod,
piece, pieces, bytes] — only with `Requests.may_author` (the owner or an author named by `author`, `Server.may_author`, set
like `may_debug`; others are answered `{error: [editor_server_authors_only]}`), the editor's zip in
pieces of `MOD_PIECE` 128 KB in order, answered `true` per piece and `{files, skipped, error}` for the last
(`Server.put_mod`: the mod in its folder, its bundles in the world's, `mods` to every player); see
`docs/security/NETWORK_SECURITY.md`. No more often than `Requests.CHAT_LINES` 5 lines per `CHAT_WINDOW` 8 s,
length up to `CHAT_MAX` 160.

- `name_animal` [id, text] names a tame animal of the player's team ([wildlife/bonds.md](../wildlife/bonds.md); SPARING): protocol
  version 39, with its trust, nature, name and parents in `tame`.
- `src/shared/net/protocol.gd` — the protocol version, the kinds of requests with their args (dig, place,
  the action in front, gather, pick up, plant, eat, drop, place/take/put out/destroy a thing, crafting and its
  queue, repair, sharpening with a whetstone, dyeing anew at a vat (`REDYE`; a thing set down near it, `REDYE_THING`), move/pour/sort/destroy in the bag and chests, revive), `request`, `reply`, `encode`, `decode`.
  Loads only `content/`. Through a socket each message is one binary frame; the first request on it is
  `hello` ([protocol version, the version of the shared code `code_version()` — the hash of `src/shared/` and
  `src/server/` that `tools/build_info.py` writes into `build_info.json`, «dev» without it, so builds that differ
  only in the client play together (decision 227); a name, the public half of the device's key, random bytes]), the
  reply `{"ok": true, "secret"}` or the refusal `version`. From it on every message, both ways, ends with a tag
  (`Seal`, protocol version 16, [identity.md](identity.md)); the first sealed one is `enter` ([the password's proof, the
  hash of the mods' files the game plays with — `Content.playing()`, the looks a new character takes — `Looks`; a
  character the world knows keeps its own, the keys servers gave before protocol 16, hidden — `OldKeys`, the character
  who comes in with what shows that the code is theirs — `CharacterCode.show`, protocol version 31]), the reply is
  a welcome `{"ok": true, "id", "name", "seed", "settings", "mods", "materials", "spawn", "at", "map"}` (`map`: what the game keeps the player's map of this world under, `WorldStore.map_name`, [saving.md](../saving.md); protocol version 21) or a refusal `{"ok": false, "why": version |
  password | full | name | banned | list | taken | wait | changed | new}` (`changed` — the code was given up for another, `new` — a code entered lately on the game's device is of a character not met here, said once, [identity.md](identity.md); `taken` — the name is taken by another in the world
  or it is the server's name or a translation key — so a name the game gave when the player set none (`[host]`, `[player_n2]`) goes in words, a player's with four figures from the device's key, `ServerLink.sent_name`; `wait` — many wrong passwords or new players in a row), after which the server
  closes the link (the refusal `version` also carries the server's `build`, `merged` and `protocol`, by which the
  game says who is to update, `ServerLink.version_note`); the refusal `mods` (decision 189: the game's mod files are not the server's) also carries
  `mods` (the server's bundles), `content` (the hash of its files) and `size`, and does not close the link: the
  game takes the files it lacks and says `enter` again (the events `mod_list` [] → [size, bytes], `mod_files`
  [[hash…]] → `mod_data` [[hash, offset, the file's size, the piece's size before packing, the piece]…]; `mods`
  [hash, size, bundles] — the server's files changed, to a game in the world; `motd` [text] — the
  server's message of the day, after the welcome and whenever it changes; `rules` [Rules.to_dict] — the
  rules of play the server runs, after the welcome and whenever they change: a game joined over a socket shows
  by them the craft tab's «get» and free building, never by its own «Testing» switches). The event `bye` — the client
  leaves on its own, `ping` [] — it is still there (after `PING_EVERY` 5 s of its silence; protocol version 3),
  the request `time` [] or [seconds] — the server's clock in seconds, answered at once (protocol version 5: the client times
  melodies by it, `ServerTime`, [audio.md](../audio.md)); with it the game says its ping once it knows it, for the host's
  window alone (at most `PING_MOST` 10 s; [server.md](server.md), «the load»),
  `kick` [why] — the server put it out. Close codes the game joins again after: `CLOSE_SILENT` 4004 (nothing heard
  for `DEAD_AFTER` 20 s), `CLOSE_SLOW` 4005 (a frame the link could not take), `CLOSE_SEAL` 4006 (a message without the right tag), `CLOSE_RENEW` 4010. Builds of different versions do not play together
  (decision 153, 5А: the code must be the same; the data may differ since decision 189). The world through a socket: `chunk` [key, size, bytes] — a chunk's record `WorldGen.pack` in
  `var_to_bytes` and zstd (the same as in the save), `forget` [key], since protocol version 17 with each chunk what is
  in it and was not told before (the things in full, lights, blueprint, cargo, fires, holes in the ice,
  [server.md](server.md) «The far land») and after it all `seen` [key…], since version 21, `cells` [[cell, material]…], `drops`
  [key, list] (through the loop — only [key]: the world is one), `taken` [id, from where]. Other players:
  `person` [[number, name, what is worn, in the team, the looks (`Character.looks`), the dyes, why they do not look at
  the game and since when on the server's clock (`Presence`, protocol version 6)]…] — who they are, when
  that changed or they came into the zone, before their `people` [[number, place, gaze step, hands, the hand at work,
  flags (`MOVING` 1, `SWIMMING` 2, `ON_GROUND` 4, `DRAWING` 32 a weapon drawn or a blow held on, protocol version
  12, `SAFE` 64 nobody may hit them now, version 16), work: kind, length, count, where to, the line's float, the raft or
  boat under them, the gesture]…] (protocol version 4, audit NET-12; `Mirror` puts the two together into the
  27-field entry `Others.take_people` reads, the 26th whether it is drawn: the figure holds its work's pose; the 27th
  whether nobody may hit them) —
  those who changed since last time, in the zone of `Session.ZONE` chunks, through a socket 20 times a second;
  `person_gone` [number] — left the zone or the world. The animals: `animal` [id, kind, tint, position], `snap`,
  `step`, `animal_gone` [id]; of a tame one within the zone also `tame` [id, its owner's number, their name, whether it
  stays, how it is kept (`Yard.shown`)], and the request `tend` [id, what] — it is stroked, told to stay or to follow, or
  taken alive into the bag (PACED; [wildlife/yard.md](../wildlife/yard.md)): protocol version 23; to one whose Hunting
  reads trails, and of one that limps to everybody, also `limp` [id, whether] and `trail` [id, the number of the first point told, the points]: the way a wild beast in the zone came by, as
  far back as the skill shows it ([wildlife/trails.md](../wildlife/trails.md)). The client's `input` carries both «on the ground» and
  the hands' work (kind, length, count — one more with each swing, where turned).
- `src/server/requests.gd` — one player's requests on the server's side (a chain of parts: `requests_base` (fields,
  helpers `_fit`, `_bag`, `_near`) ← `requests_hands` ← `requests_things` ← `requests_plans` ← `requests_bags` ←
  `requests_social` ← `requests`; each part's `_rule_<part>` does its kinds, `_rule` asks them in turn): `handle(msg)` → a reply; a request's
  number grows by one, a repeat of the same number is answered as the first time and is not done again, a
  number below the last is refused (`null`); the args are checked by types (`_fit`), a request that does not
  fit is answered `null`; through a socket and through the loop alike (`paced`) the hands' work goes at its pace: a request from `PACED`
  (dig, place, act, gather, plant, place a thing or light) adds the seconds of its swing, and one that comes
  when more than `WORK_AHEAD` 2 s of them lie ahead is refused (`{}` or `false`); a request of `SPARING`
  (`team_name`, `land_rights`, `land_color`, `gesture`, `prop_ring`, `thank`, `board_*`, `name_place`, `unname_place`, `presence`: each change of land is sent to every player, a bell is
  heard far) is done at
  most `SPARING_TIMES` 6 times in `SPARING_WINDOW` 2 s, the rest answered `false` (audit NET-3); a dead player's request not in
  `WHILE_DEAD` is refused the same way; what looks wrong — the
  signal `flagged` into the server's log; putting out a fire on someone else's land — by the right «build»;
  chests are named by the thing's cell (`Placed.at`), the player's bag — `null`, a bag or chest lying in the
  bag — by the cell's number (a number: `_bag` opens them with `Inventory.open`, after the request `_do`
  puts the things back with `Inventory.close`; the open thing itself is not moved by the request, `move_all`
  skips it); what `bag_move` and `bag_all` into a placed chest find no room for there goes on into the other
  ordinary chests (`Items.is_chest`: never into a rack, a trap, a hive or a box for travellers, decision 236) within the
  hand's reach that the player may open (right «chests»), nearest first, onto
  their stacks of the same thing first (`_chests_beyond`, `Inventory.move_slot_to`): 0 things moved (the
  window's «The chest is full») only when every chest near is full. A store of another kind that the player chose (a bait
  into a trap, juice into a fermenting barrel) takes all it has room for first, only the rest goes on into the chests
  (`_turns`). `bag_spread` puts each stack from the slot asked on into the nearest of those ordinary chests
  (`_plain_chests`) that holds its like, onto its stacks, then into its free slots, the rest into the next that has it;
  what has no like near, or no room by it, goes to things of its kind (`Items.category`), the chest most given over to
  the kind first (its stacks there by their share of the chest), and then into the nearest with room
  (`Inventory.spread_to`, the order in `_way`). A store named (a strip's own button in the bag window) gets only what lies
  in it already. The favourites it brings, a bag with things in it and, unless it asks for them too, the tools stay;
  the reply is [item id → how many went, the ids of which some found no room]. `bag_all` may bring favourites that stay as
  well (the bag window's lock). Into a station that works by itself (`_station`: a kiln, a drying rack) the same `bag_put`,
  `bag_move` and `bag_all` lay in only what something is made of there (`StationLoads.lay`, `lay_all`), and out of a slot
  at work take it back whole (`take_back`); the quiver worn is named `"quiver"` and takes arrows only; `work_turn` makes another thing of it. One lying in the bag takes nothing in
  (`_packed_station`), and `bag_spread` puts nothing into a station. `outfit_wear` puts on an outfit remembered (`Outfits`, [bag-vitals.md](../character/bag-vitals.md))
  out of the bag and the same ordinary chests (`_chests_open`), all of it or, with no room for what comes off, nothing: the reply is
  the ids found nowhere; `outfit_save` remembers what is worn, or names one anew, `outfit_forget` drops one. Loads only `src/shared/`.
