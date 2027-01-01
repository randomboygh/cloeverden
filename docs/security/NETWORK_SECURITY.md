# Defence of the network protocol

Status: ACTIVE (stage 7, 2026-11-06). How the server accepts the client's bytes. The whole protocol —
[../systems/network.md](../systems/network.md); the threat model — [THREAT_MODEL.md](THREAT_MODEL.md). A
Russian copy: [NETWORK_SECURITY_RU.md](NETWORK_SECURITY_RU.md).

## Transport (`src/server/server.gd`)

| What | Value | What happens beyond it |
|---|---|---|
| An incoming frame | `INBOUND` 256 KB (the outgoing `BUFFER` 4 MB for chunks) | the frame is not accepted |
| Connections with no greeting | `PENDING_MAX` 16, from one address `PENDING_PER_ADDRESS` 4 (not for this machine: a tunnel's all come from it) | over `PENDING_MAX` the oldest silent one is closed, from one address over 4 the new one; an entry in the log |
| Time for the WebSocket handshake | `HANDSHAKE_WAIT` 3 s | the connection is closed |
| Time for the greeting | `HELLO_WAIT` 10 s | closing with code 4000 |
| Silence after the greeting | `Protocol.DEAD_AFTER` 20 s (the client pings after 5 s of its own) | closing with code 4004, the character lingers; an entry `silent` |
| Waiting to go out | `STREAM_ROOM` 256 KB; `BUFFER` 4 MB, `QUEUED_MAX` frames | above the room the world's stream waits; a frame not taken — closing with code 4005, the game joins again; an entry `slow` |
| The question what the server is (`about`, asked instead of the greeting) | `ABOUT_ASKS` 12 per `ABOUT_WINDOW` 10 s from an address, `ABOUT_ASKS_LOCAL` 60 from this machine (a tunnel's all come from it) | closing with code 4000 `wait`, an entry `about`; the connection answered counts among those without a greeting until the asker closes it (`PENDING_PER_ADDRESS`, `HELLO_WAIT`). It tells anyone the name, the players' number, whether a password is asked, the version and the rules of fighting; never the world, who plays, the password or the message of the day |
| Messages per second | `MSG_RATE` 300, in a burst up to `MSG_BURST` 600 | the extra ones are not read and counted (the count fades `FLOOD_FADE` ¼ of `MSG_RATE` a second, so a steady excess past about 375 a second is put out); at `FLOOD_KICK` 3 s worth of `MSG_RATE` counted (900) — disconnection, code 4003 (audit 2026-12-03 NET-109) |
| The body's place (`input`) | `INPUT_RATE` 120, in a burst up to `INPUT_BURST` 240, apart from `MSG_RATE` | the extra ones are let go (a newer one follows), each counting `INPUT_REFUSED` ¼ towards `FLOOD_KICK`; never a request's room (the client sends at most one a 16 ms, audit 2026-12-03 NET-103); one longer than `INPUT_BYTES` 1 KB is counted as any message |
| Work for one connection | `WORK_SHARE` ¼ of the server's time, `WORK_BURST` 0.25 s at once (`Server._take_in_turn`) | nothing is refused: its messages wait, in their order, and each is done with the hands as they were when it came (`Player.grip`); an `input` never waits (a place told late looks like a leap). At `WAITING_NOTED` 60 waiting an entry `load`; past `WAITING_MOST` 600 of them or `WAITING_BYTES` 1 MB it is a flood. What the others are told of such work is not limited by it: someone undoing and redoing whole blueprints within their share still sends each other player about 0.4 MB a second |
| A wrong password | `PASSWORD_TRIES` 8 per `PASSWORD_WINDOW` 60 s from an address; this machine's (a tunnel's) by the name tried, and `PASSWORD_TRIES_LOCAL` 40 of all names | new players from the address (the name) — a refusal `wait`; a player the world knows gets in; the addresses past the window are dropped once a `PRUNE_EVERY` 60 s (`_prune`, with the security log's old kinds) |
| New players | `NEW_PLAYERS` 10 per `NEW_WINDOW` 60 s from an address, `NEW_PLAYERS_LOCAL` 30 from this machine (a tunnel's all come from it) | a refusal `wait` (players' files do not pile up without limit); those here when the server went over to another world count as known (`moved_keys`, NET-105) |
| A message without the right tag (`Seal`) | none | closing with code 4006, nothing of it done, the game joins again; an entry `seal` |
| A player coming in again | `REJOIN_BURST` 4 in a row, then one a `REJOIN_GAP` 2 s | a refusal `wait`: each rejoin brings the whole join again (audit 2026-12-03 NET-102) |

`bytes_to_var` parses a frame without objects (`allow_objects` is off): no engine object is created from the
network. A message that is not an array, a kind that is not a string — an entry `malformed` in the log, the
message is skipped. The comparisons of a message's kind go after the check of the type, so garbage does not
crash a server function. Behind a Cloudflare tunnel all connections come from this same machine: the limits
by address are shared for them, so a player the world knows does not suffer from another's password guessing.

After the greeting every message, both ways, ends with a tag made of a secret only the server and the player's device
have (`Seal`, protocol version 16): one who stands between them can pass the messages on but change, add, hold back or
repeat none ([../systems/network/identity.md](../systems/network/identity.md)). The number in the tag counts what came:
a message not read for its pace moves it on (`Seal.skip`), one that waits for its turn is opened as it comes (`_opened`). The tags hide nothing: over `ws://` the messages are read on
the way.

## The greeting (`Server._hello`, `_enter`, `_refusal`)

- `hello` in plain: the versions of the protocol and the shared code (`Protocol.code_version`) match, the public half of
  the device's key is one (`Seal.is_public`: 256 bytes, the top bit and the lowest set), the salt has its size
  (`_speaks`, else `WHY_VERSION`). Which device the hello says it is counts only once `enter` came with the right tag: the
  secret it is made of is read by that device alone.
- `enter`: the proof of the password, the hash of the mods' files, the looks (`Looks.clean`), the old keys
  (`OldKeys.is_hidden`: at most 64), the character (`CharacterCode.is_shown`: at most 16 codes given up), each of its
  type. The character's signature must be right for this connection (`holds`), else `CLOSE_SEAL` and an entry `code`: bytes
  that are no point of the curve are nobody's, quietly. What the player was known by before is looked through once a
  connection, only with the right password (`_come_over`); a code given up comes in no more (`WHY_CHANGED`, `retired`).
- The name is cleaned by `Protocol.clean_text` (`typed_text.gd`: control characters, line breaks, direction marks, letters and spaces that
  show nothing, more than `MARKS_MOST` 4 accents on one letter: two names that look the same are the same), not empty (`WHY_NAME`), not from `RESERVED_NAMES`, not a phrase key (`[bag_is_full]`,
  which would be put into words where the name is shown) and not taken by another player in the world (`WHY_TAKEN`).
- The password never goes over the wire: its proof (`Seal.proof`) is compared in constant time (`_same`).
- A ban by key and by name (`WHY_BANNED`); the whitelist — a name bound to the key it came with first
  (`access.listed_keys`, `WHY_LIST`). A ban by an old key goes over to the device that shows it. Neither stops the player
  whose computer the server runs on: the lists may have come with a world given to them.
- The key of a player (`Account.key`) is `h:` + the SHA-256 of the public half of their code: no secret, so neither
  `access.json` nor the names of the players' files give anybody a way in. A key a server gave before protocol 16 is
  kept as `h:` + its SHA-256 (`Server.kept`; an older file is hashed on loading).
- The bots a server starts take its password from the environment (`Protocol.PASSWORD_ENV`), not the command
  line other users of the machine can read. `server.cfg` keeps the password itself (the host's window shows
  it): it is a secret file.

## Requests (`src/server/requests.gd`)

Each request is `[kind, number, arguments]`. The number grows: a repeat of the same one is answered with the
former answer and is not done again, a smaller one is refused (`null`). The arguments are checked by types
(`_fit`). A float that may be kept is checked by `is_finite` too: a NaN passes any `clampf`, and a save that holds one does not
read again (a melody's pace, `Melody.clean`). All the players' requests are done one whole at a time, with no tick between them: two who took
one stack will not double it. While the player is dead only `WHILE_DEAD` is done (revive, prepare, the fight's
end, chat, teams, land, switches, mods, sort); anything else is refused (`{}` or `false`, not flagged: a request
sent in the moment of dying is no cheat), and `Player.take_input` keeps the dead body where it lies (audit GAME-101).

| Request | What the server checks |
|---|---|
| `dig`, `place`, `front`, `gather`, `plant`, `plant_at`, `prop_put`, `light_put` | the reach of the tool or hand, land rights (for a thing — at each cell it fills and at its corner), strengths; the side of a block is one of the six (`_is_face`); **pace** — `paced`, no more than `WORK_AHEAD` 2 s of work ahead |
| `eat`, `throw`, `wear`, `repair` | the cell's number within the bag's bounds |
| `sharpen` | the same, and that the bag holds a whetstone that takes the tool there and the tool needs it (`Whetstone.why_not`): each one wears the stone and grinds some of the tool off, so there is nothing to win by sending it fast |
| `bag_put`, `bag_move`, `bag_all`, `sort`, `bag_destroy` | cells within bounds (and in `Inventory`), the chest (or a raft's or boat's cargo, named by its id as a String) within a store's reach (`WorldActions.STORE_REACH`) and by the right «chests», an open bag is not put into itself; into a station only by its recipes the player's own skills open (`StationLoads`), one lying in the bag takes nothing in |
| `work_turn` | the cell of a station within the hand's reach and by the right «chests», a slot of it with work of this version in it, a recipe of that station made of the thing lying there and open to the player |
| `pot_cook` | the cell as `work_turn`'s, a station a pot hangs over; a list of 1–4 ids, each a product (anything else: the request is dropped); a pot in the bag, the skill, the products and the water in the bag or the chests near, room in the station (`PotCook`) |
| `bag_spread` | a slot (one counted from the end is the first), a list, of which at most `Inventory.FAVOURITES_MAX` strings are read (`bag_all`'s and `sort`'s favourites the same), and a bool; with no store named only the ordinary chests within a store's reach (`WorldActions.STORE_REACH`) and by the right «chests» get anything, one named is checked as `bag_put`'s |
| `outfit_wear`, `outfit_forget` | the number of an outfit the player has; put on out of their own bag and only the ordinary chests within a store's reach (`WorldActions.STORE_REACH`) and by the right «chests» (`Requests._chests_open`); **pace** — `outfit_wear` with `Requests.SPARING` |
| `outfit_save` | a number of an outfit or the next one, at most `Outfits.MOST` 6; the name a player's text cut to `NAME_LONG` 16, the picture one of `Outfits.PICTURES`; what it holds is never sent, only what is worn is taken; **pace** — `Requests.SPARING` |
| `prop_take`, `prop_open`, `prop_destroy`, `lie_in`, `sit_on` | the thing within the hand's reach (one that stores things within a store's), land rights where it stands (`Placed.lets`: at each cell it fills, not only at the corner it is named by); `prop_take` may name its item too, a string only compared with what stands there (`Placed.named`) |
| `prop_move` | two cells and a turn 0..3; the thing within the hand's reach and `Placed.movable`, its new place within `Tools.PLACE_REACH` and free, land rights at both ends (at each cell it fills); a door, a window or a hatch only with the face's side −1..3 (`Placed.move_opening`; of three parts only its own cell and its turn + 2, a turn the other way round): land rights at its old cell and each new cell it cuts, the blocks it puts back paid by those it cut or the bag's, else ghost blocks (capped by `Plans.MAX_CELLS`); **pace** — `paced` |
| `gesture` | the name is a string from `Gestures.LIST` or ""; changes nothing in the world |
| `prop_ring` | the bell within the hand's reach, the right «doors»; not again while it sounds (`Placed.BELL_GAP` 2 s); at most `SPARING_TIMES` 6 per `SPARING_WINDOW` 2 s (`Requests.SPARING`) |
| `prop_pluck` | an archery target (the arrows in it) or a cup of sap within the hand's reach; from a cup only the whole portions run into it, on another's land by the right «harvest»; **pace** — like the hands' work (`PACED`) |
| `sign_write`, `sign_turn` | the sign within the hand's reach, the right «build»; the text is a string of no more than `Requests.SIGN_MAX` 600, the lines are cleaned by `Protocol.clean_text` and cut to the sign (`Placed.sign_text`); **pace** — like the hands' work (`PACED`) |
| `mend` | a `Vector3i` cell that is cracked (`WorldData.is_cracked`), within `Tools.PLACE_REACH`, the right «build» (`Decay.mend`); free, nothing is taken or given; **pace** — like the hands' work (`PACED`) |
| `prop_fire` | within reach; to put out — only by the right «build» on another's land |
| `plan` | the kind of figure, the size by the corners before building (`Plans.too_big`), the corners within `PLAN_REACH` 64 cells of the player, the right «build» at each cell; the eraser also takes the things set down in its box, each as a tap takes it (`_take_things_in`), so up to those 64 cells away; another player's on land nobody claimed only within the hand's reach (`Placed.strangers`) |
| `plan_turn` | a `Vector3i` cell within `PLAN_REACH` of the player; only the ghost's forms of the lone column there are turned (`Plans.turn_form`), each cell by the right «build»; nothing is built or taken |
| `plan_thing` | the id a string of a thing (a `prop`, not a block), a `Vector3i` aim within `PLAN_REACH`, a view turn 0..3, `kept` a bool, the face −1..3; one is in the bag (nothing is taken: the bag pays when it is built), at most `Plans.MAX_THINGS` 200 ghost things, a free place in the world as the blueprint will stand built (`Placed.ghost_spot`), the right «build» at each cell it fills; nothing is built |
| `plan_thing_move`, `plan_thing_take` | the ghost thing's cell and its new one within `PLAN_REACH`, a turn 0..3, the face −1..3; the right «build» at its cell and at each cell it comes to; the new place found as for a new one (`Placed.ghost_move_spot`; an opening turned the other way round only where it stands, `Placed.flip_spot`); its ghost wall goes back into the cells it leaves; nothing is built or taken |
| `plan_undo`, `plan_redo` | no args; the player's own history only (`Requests.history`, `PlanHistory.MAX` 50 steps, not saved); a cell is put back only where it is still as the step left it, within `PLAN_REACH`, with the right «build», never on a block built meanwhile; nothing is built or taken from the bag |
| `prop_put_at` | the id a string, a `Vector3i` aim; the long form: a turn 0..3, `kept` a bool, the face -1..3; the thing in the bag, the place within `Tools.PLACE_REACH`, free, land rights at each cell it fills; **pace** — `paced` |
| `craft`, `craft_cancel`, `craft_pause` | the recipe is known, the station is near, the materials are there; the debit and the issue — whole; a cancel returns what was taken, as it was |
| `craft_free` | only with the rule `free_items` (off by default, on a server — from its settings); the recipe's id is a string from the registry |
| `give_all` | a bool; `true` only with the rule `free_items`, the bag at most `Inventory.MOST_GROWN` slots wider; `false` only narrows one's own bag |
| `chat`, `team_chat` | `clean_text`, up to `CHAT_MAX` 160 characters (a command, which begins with «/», `COMMAND_MAX` 400), `CHAT_LINES` 5 per `CHAT_WINDOW` 8 s |
| `team_*`, `land_*`, `fight_brave` | the rules of `Teams`, `Territory`, `Fights` by the server's player number; `team_name`, `land_rights`, `land_color`, `gesture` and `prop_ring` at most `SPARING_TIMES` 6 per `SPARING_WINDOW` 2 s (`Requests.SPARING`, audit NET-3) |
| `revive` | only the dead, only at their own points; where they fell only with the playtest switches (`may_cheat`, always in single player) |
| `prepare` | the dead: as `revive` takes the point; the living: only with the playtest switches (`may_cheat`, always in one's own game), clamped as the cheat `at` |
| `kit`, `clear_land` | no args; only with the playtest switches (`may_cheat`); off a test server they go to its log; `kit` gives only what the bag and body lack (`security_test` `_test_kit_and_land`) |

## The body (`src/server/player.gd`, `input`)

By the socket, and by the loop of single player in the developer mode (`check_moves`, `LocalHost.check_own_moves`; a player's
own world trusts its own body otherwise, user 2026-12-10):

- the place — `_take_claim`: the server's body walks to the sent place in the time since the last `input` (no
  more than `CLAIM_GAP_MAX` 0.5 s and no more than has passed: frequent messages give no extra path); the
  place is taken if the body has got closer than `MOVE_TOLERANCE` 2.5 cells and the place is not inside a
  wall; the server's body is pulled to the accepted place no faster than `CATCH_UP` 2 cells a second;
  `STRIKES` 10 refusals in a row — `teleport`;
- the feet — the cell of the accepted place, the gaze — one of 8 steps, jumps in the air of the test page are
  not taken, the screen's size up to `VIEW_MAX`, non-numeric values (NaN, infinity) — the message is skipped;
- the hands — `in_hands`: only what is in the bag; one thing — in one hand; the others see the same `in_hands` in
  `people`, never the claimed names, which are cut to `ID_MOST` 64 characters (a work's length to `WORK_MOST` 600 s;
  audit NET-7);
- a jump — a rise no walk makes (more than `Body.STEP_UP` while on the ground) is counted and paid for in
  stamina whether the client says it jumped or not (audit NET-18).

By the loop (single player) everything is taken as it is: the player is the server.

## The mods' files (`content_host.gd`, `mod_fetch.gd`, decision 189)

A game whose files differ from the server's is refused with `WHY_MODS` and keeps its link, with no character,
to take the files; both sides distrust what comes.

The server, to a link that takes files:

| What | Value | What happens beyond it |
|---|---|---|
| Time to take the files and greet again, and to ask for nothing | `FETCH_LIFE` 60 s + the files' size at `FETCH_SLOWEST` 16 KB/s, never past `FETCH_WAIT` 900 s; `FETCH_IDLE` 30 s without a piece asked for or sent (the list again or an `enter` again do not count, NET-104) | closing with code 4000 |
| Links taking files at once, and from one address (not this machine's: a tunnel's) | `FETCHING_MAX` 32, `FETCHING_PER_ADDRESS` 4 | a refusal `wait` |
| Hashes in one `mod_files`, and waiting in all | `ASK_MAX` 256, `QUEUE_MAX` 4096 | the message is not taken (`malformed`) |
| Lists sent to one link | `LISTS_MAX` 8 | no answer |
| Bytes of files sent to one link | `SENT_MAX` 3 sets | the files come back as «cannot give» |
| Speed | `RATE` 2 MB/s, `BURST` 512 KB, nothing added above `BUFFERED_MAX` 512 KB waiting | the rest waits |

A file is found by its hash in the list read from disk, never by a path from the socket: nothing outside the
world's set can be asked for. Only a greeting right in all but the files (the password, the ban, the
whitelist) opens the files; such a link is counted apart from those without a greeting (all of a tunnel's
come from one address), and the message rate (`MSG_RATE`) holds for it too. A file changed on disk after the list was read is not sent (its
hash is checked again): the host is told to `reload`.

The game, of a server (`ModFiles.unpack`, `may_be`, `ModCache.store`):

- the list: packed no more than `LIST_MAX` 4 MB, `FILES_MAX` 20000 files, a file up to `FILE_MAX` 8 MB, the
  set up to `SET_MAX` 256 MB; a path is plain letters, digits, `_`, `-`, `+`, `.` and `/`, no part beginning
  or ending with a dot, at most `PATH_MAX` 160 characters, ending in `.yaml`, `.png` or `.wav` (`valid_path`); the list's hash
  must be the one the refusal named;
- a file: the bytes' hash is the list's, the size is the list's, a piece unpacks to no more than `PIECE_MAX`
  1 MB; a picture has a PNG header and sides up to `PICTURE_MAX` 2048, a sound a RIFF/WAVE header, a YAML is
  read by the game's own parser (`yaml.gd`: dictionaries, arrays, strings and numbers only); it is kept under its hash in `user://mod_cache`, never under the server's path;
- more than `ASK_ABOVE` 50 MB is taken only after the player agrees; a server silent for `STALL` 20 s ends
  the taking; after `MODS_TRIES` 3 refusals in a row the game stops trying;
- what comes is data only: YAML, pictures, sounds, translations. No script, scene or resource is loaded from
  a server (the kinds are a closed list), and the cache passes `LIMIT` 200 MB only until the next trim;
- a list may lack files or hold a picture that does not read: those are then the game's own (`Content.real`); without
  what every land is made of (`Mat.has_known`) the game leaves, saying so (`ServerLink.give_up`);
- a chunk (`RemoteGen._fits`): its own place, no unknown material, no level over the top, trees and bushes of known
  kinds inside it; else it is not taken, and while the world still loads the game leaves the server. The restore and
  the mesher go past a row or column that broke off (`WorldGen.step`, `ChunkMesher.step`), never begin it again.

A server's files are used only while the game is on that server: the menu and other worlds read the game's
own (`Content.serve({})`).

## An author's mod put on the server (`Protocol.MOD_PUT`, `Requests._mod_put`, `Server.put_mod`)

The content editor of an author sends its own mod's zip in pieces; the server distrusts all of it:

| What | Value | What happens beyond it |
|---|---|---|
| Who | the owner or an author the owner named (`author`; `Requests.may_author`, set from `Server.may_author` with each message) | error `[editor_server_authors_only]` (a player's editor tries; the right may come while they play) |
| A piece | `MOD_PIECE` 128 KB (under `INBOUND` 256 KB), not empty, in order, `MOD_PIECES` 64 at most | the pieces so far dropped, `false`, noted `malformed` |
| How often | one mod each `MOD_PUT_EVERY` 5 s per player | `false`, noted `pace` |
| The mod | an id of `OwnMods.valid_id`; not one of the game's or any other mod that is not own there | error `[editor_server_not_own]`, noted `author` |
| The zip | `ModZip.unpack_mod`: the sizes from the zip's own list (`ZIP_MAX`, `UNPACKED_MAX`, `FILE_MAX`), only `valid_path` names under `<mod>/`, unpacked aside and put in place only with the mod's `mod.yaml` (`own: true`, its id) | error `[the_zip_is_not_that_mod]`, the mod's folder untouched |

What comes is data only, as the files a server gives (YAML, pictures, sounds); the players take it as any
reload (`MODS`, `ASK_ABOVE` asks them above 50 MB). The log names who put which mod.

## The home network's questions (`lan_beacon.gd`, `lan.gd`; [lan.md](../systems/network/lan.md))

UDP beside the WebSocket, so a server is found in the home network. The server answers only the question's exact
bytes, only from a private address (`Lan.is_private`), once per `LanBeacon.REPLY_GAP` 0.5 s an address and
`REPLIES_MOST` 32 a second in all, reading at most `READ_MOST` 64 a frame: it is no amplifier for strangers. The
game lists only a card of at most `Lan.PACKET_MOST` 512 bytes from a private IPv4, of this game, with every number
typed and in bounds and the name through `Protocol.clean_text`. The card carries nothing secret. Tests:
`security_test` `_test_lan`.

## What a server cannot make the client do (audit NET-16, DATA-7, DATA-8)

A `chunk` says it unpacks to at most `RemoteGen.CHUNK_MOST` 8 MB, else it is not unpacked; `teleport`, `knock` and
`push` with NaN or infinity are skipped. A mod set of more than `Mat.MOST` 255 materials keeps the first 255 and
says the rest were left out (`Mat.engine_problems`, returned by `Mods.activate` / `rescan` with the loader's
problems); YAML nested deeper than `Yaml.MAX_DEPTH` 64 is an error of its file.

What a server says to keep the player's map of its world under (`map` of the welcome) names a folder on their device:
only 32 hex figures are taken (`ServerLink.map_name`, `WorldStore.is_number`), with anything else no map is kept. A server
cannot give the name of another's world: it is a hash of that world's number, which nobody is told, and of the player
(`WorldStore.map_name`). Else one that calls itself a friend's world would have the friend's map and the markers shown to
the team passed on to its own people (`map_piece`, `marks_share`). The maps of all the servers' worlds take at most
`MapKeeper.LIMIT` together, and what is read from their files is checked like any other word (`Seen.take`,
`MapShare.from_dict`, `Markers.from_dict`; no objects are unpacked). Tests: `security_test` `_test_map_name`,
`map_keeper_test`.

## The host's commands

Who may give which is one table (`Server.refusal`): `COMMANDS`, and for `test` by its first word `TEST_ROLES`
(`world`, `new`, `mod`, `stop` the owner's, the rest a host's; anyone on a playtest server); `TestCommands` only
does the work. The hash of a key from before protocol 16 (`ServerAccess.kept`) is computed as the lists
are read, not on every message (audit NET-8). `tp` goes no farther than `Cheats.MOST_FAR`; the real weather's answers are read up to 64 KB, and the
setting's hint names the services the server's address goes to (audit NET-20). A new player's record is written
only after `NEWCOMER_KEPT` 120 s in the world, or once they are in a team or claimed land (`Server.keeps`, audit
NET-17).

## The door of a world (`src/shared/world/door.gd`, `src/server/host_door.gd`)

On a computer whoever plays a world listens on a port of `127.0.0.1`, and the game does the host's work on its server apart
through it ([apart.md](../systems/network/apart.md)). It cannot be reached from the network, a tunnel included (that leads
to the game's port alone). A program of another account of the same computer can come to the port, so:

- the first 32 bytes are the word of the world's mark, `running.json`, which only this account can read (0600); nothing
  else is read before it, it is compared in constant time (`Door.Line.hear`), and whoever says another is put out;
- at most 8 guests, 5 s to say the word, 1 MB a message; the bytes are read without objects, and every field's type is
  looked at (`HostDoor.answer`);
- the word goes on no command line and into no log; the server's password is told through the door, as it stands in
  `server.cfg` beside the mark.

## What the client sees

A changed client reads everything the server sends, so the server sends no more than an honest screen shows (decision
244): what the player's own map and view do not show is not told at all. The other way round holds too: an honest player
loses nothing by it, on any device: in the light players see one another as far as before, and in the dark one is told
of as near as the eye makes them out on a screen of any kind ([server.md](../systems/network/server.md) «Strangers in
the dark»).

| What | When it is told (`PlayerLink`, [server.md](../systems/network/server.md) «The far land») |
|---|---|
| The ground, trees, what lies on it, cracks | the chunks of the player's zone, `Session.reach_for` their screen |
| What a chest holds, whether a fire burns, a door is open, what lies on a table or is written in a note, book or picture, who made it | with the thing's chunk |
| Where a thing stands, its turn, a sign's words | the player's own (the host's from the time they played alone too, they have one number), their team's and the camp of the start everywhere; a stranger's with its chunk, and the map keeps it as it was seen last, from visit to visit (`Seen`) |
| That somebody is about at a stranger's base: a thing set down or taken away, a chest opened, a book taken, a ball kicked | with the thing's chunk |
| What is ripe, ready or hungry at home (`HOME_CHORES`) | when asked: on the player's own and their team's land, and their own animals, wherever they are; nothing of a stranger's |
| What the team needs (`ERRANDS`) | to those of the team alone; how many lie in chests only of their land and where who asked may open them; the names of who asked |
| The land claimed and whose it is | the player's own and their team's everywhere; a stranger's with its chunk, kept as it was seen last |
| Lights set down, the blueprint, a forest fire, holes in the ice | with their chunk |
| A raft's or boat's place / its cargo | the player's own and their team's everywhere (whoever rowed it last), a stranger's with its chunk, kept as it was seen last / with the chunk it is in |
| Animals | within the zone and one chunk more; a stranger's tame one that goes with them, only while they are known by name |
| Other players | within `Session.ZONE`, the same for every screen; out of the light only as near as the sky's light lets see them (`Sight`: 10 cells on a night with no moon), and their name and number only when they would be known (4 cells there, else `PlayerLink._number` makes up a number); the team everywhere on the map |
| Who hides behind a wall or a crown | told, as the view turns; only the game itself hides their name |
| Whose a stranger's raft or boat is, where music in the dark is played | not told: `Vessels.ANOTHER`; about, by steps of `HEARD_STEP` (`music_at`) |
| Who laid in what a kiln or a rack works on, and who is owed points for what is done there | not told, to anyone (`Inventory.nameless`) |

The test is `tests/unit/net/far_world_test.gd`: a base full of secrets, a player far from it, and none of the secrets' names in
anything the server sent. In `request_fuzz_test.gd` a stranger far off listens while thousands of requests are played: no
event may name a place there. A new kind of thing in the world goes into the first one's `_base` and `SECRETS`; a new event
that names a place asks `PlayerLink._sent` first.

For those in the dark they are `tests/unit/people/sight_test.gd` (the rule, what each event says of a shape) and, in
`request_fuzz_test.gd`, a listener near by on nights with no moon: no event may hold the number of a player they do not
know by name. A new event that names a player says `PlayerLink._number(p)`, never `p.id`, and a request that names one
finds them by `Requests._told`.

The engine's errors and the internal reasons do not go to the client: a refusal is `null`, `false` or `{}`, a
refusal of the greeting — one of `WHY_*`, a disconnection — a short phrase and a code. The security log is
only on the server, and so are the journal of who killed whom and the players' numbers in fights
([ANTI_CHEAT.md](ANTI_CHEAT.md)): no event carries them, the host reads them in the server's window or by a command.
