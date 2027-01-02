# The server

Part of [Protocol and server](../network.md). The character on the server, the link of a player, the server node, saving, settings, the tunnel, the console.

- `src/server/player.gd` (extends `src/shared/game/player/character.gd`) — the player's character on the server,
  `who` for the rules: the body and hands are as the client sent them in `input` (`take_input`: the place, the
  feet's cell, the gaze step, hands, the hand at work, the brush, walking, swimming, jumped, jumps in the air,
  pressed against something, the screen — the direction of its width along the ground and the half-sizes in
  world units, `Character.view_right` / `view_half`, on the ground, the hands' work); `_where` gives the
  accepted place. Through a socket, and through the loop of single player in the developer mode (`LocalHost.check_own_moves`, user 2026-12-10; audit NET-11 checked it always), the sent place is checked (`check_moves`, decision 153, 3А): the server's
  body `ServerBody` (the same `body.gd`, with the session's world and clock) goes from its place (`_sim`) to
  the sent one in the time since the last `input` — no more than `CLAIM_GAP_MAX` 0.5 s and no more than has
  passed, so frequent messages give no extra path, walked in steps of 0.05 s (`Body.STEP_MOST`: a phone back from
  the background no longer drops the server's body through the floor into a cave) — by the world's rules: walls, slopes, water, the pace from
  load and weather; a place farther than `MOVE_TOLERANCE` 2.5 cells from where the body got to, or inside a wall
  (`Body.blocked`), is not taken, the player stays where the body got to, and after `STRIKES` 10 such in a row
  the client is put there (`moved` → `teleport`); to the accepted place the server's body is pulled no faster
  than `CATCH_UP` 2 cells per second (ice, corners). Also there: the feet are the accepted place's cell, the
  gaze is a step of 8, the test page's jumps in the air are not taken, the screen up to `VIEW_MAX`, an `input`
  with NaN is skipped, the hands — `in_hands`: only what is in the bag
  ([../security/NETWORK_SECURITY.md](../../security/NETWORK_SECURITY.md)). Through the loop everything is taken as
  it is. A fire's push moves the server's body and goes out as a signal. What it says, lays on the ground,
  where it is put and how it is pushed — the signals `said`, `laid`, `moved`, `knocked`, `tool_used` (it does
  not hold the workshop: the workshop holds it).
- `src/server/player_link.gd` — one player on the server: makes `Player`, `Workshop`, `Requests`, enters the
  session (`add_player`, `leave` — and disconnects from the session's signals); `handle(bytes)` — a request →
  the reply's bytes, the event `input` → the body; the rules' signals set flags, `flush()` gives the events at
  once: `you` (the bag only when it changed; the state `to_dict` — with it the raft or boat one sits in, `riding` —,
  the home and the respawns when a state signal came, after a bag change only the parts that differ from the last
  told (`_told`); where one was thrown from always; 2026-11-27 audit NET-12), `vitals` only when changed, `line` (the player's line float and a bite,
  `Character.line` / `bite`, when changed), `knowledge` when something new is known (only the parts of `Knowledge.to_dict` that differ from the last told, `_knows`; all of them on entry), `skills` (the skill points,
  no more than once a second, at once on a new level), `shop` (the queue, pause), `clock` (the clock's snapshot
  `Clock.snapshot`) on entry and then once per `CLOCK_EVERY` 0.25 s, on entry `props` (every thing
  as `Placed.record`, nearest the body first, in pieces of `PROPS_PIECE` 128 things, `PROPS_PIECES` 2 a flush
  from the stream's room, the first one in the joining flush clearing the client's copy; a thing taken out before
  its piece is not told, one placed meanwhile goes as `prop`: a big base never makes a frame past `BUFFER`,
  audit 2026-12-03 NET-101), `vessels` (rafts and boats `Vessels.record`; then `vessel` on launching and moving,
  `vessel_gone` when taken up, `vessel_cargo` for each laden one and at each change of what one carries) and `animal` for each animal
  (all this whole through the loop; through a socket far less, see «The far land» below), then the accumulated `say`, `made`, `drops` (a
  chunk), `teleport`, `knock`, `prop` (a thing placed, the record as in `to_list`), `prop_gone` (a cell and the item),
  `prop_lit` (a cell, lit), `prop_fuel` (a cell, seconds of fuel, for a stove with `fire.keeps_heat` those its stone warms on), `prop_water` (a cell, the water in a rain catcher or the sap in a cup), `chest` (a cell, `Inventory.to_dict` — the
  chest's signal `changed` is connected with the cell in `bind`, not with the record), `animal` (number, kind,
  tint, place), `animal_gone`, `step` (a paw's track); at the end `snap` — the animals that stepped since the
  last `flush` and stand not where they were named (`_snapped` by number; looks only at `Wildlife.moved` and
  those born since the last snapshot, after a full `flush` — at all), and `push` (what the animals pushed the
  body with, `Session.push_on` is taken once), and `person` / `people` / `person_gone` — other players in the zone whom the player
  sees («Strangers in the dark» below): who they
  are (`person`, `_persons`) when that changed or they came in, before how they move (`people`, a compact entry, `_people`)
  when that changed (a dead one — left), through a socket once per `people_every` 0.05 s. The
  host calls `flush` after every request (the events come before the reply) and after every tick. `snap_every`
  — seconds between snapshots of the animals (0 — every `flush`, the loop; the server over the network sets
  `Server.SNAP_EVERY` 0.1); an animal more than `Session.reach_for(view_half) + 1` chunks from the player is
  left out of the snapshots and its paw prints (`_far`, `_far_ones`) and told once it comes nearer, even
  standing still; `rejoin()` — the player came back on a new link: the request numbers are from one
  again, the next `flush` is full, as on entry; while a full `flush` lies ahead, `born` is not piled up (the
  animals come with the first player, and each would be named twice). `send_world` (set by `Server`: through a
  socket) — the link keeps the copy of the client's world: `_sent` — the chunks the client has; in every
  `flush` (`_world_events`) — `cells` by edits (`actions.cell_changed`, `actions.cells_set` — all cells of a
  felled tree, `placed.cell_changed`) in the client's chunks, the chunks whose look changed (`looks_changed`:
  berries, a bush; or much of it changed at once, `chunk_changed`: a wood blown down — the chunk is sent anew whole, the record carries `turf`, bushes, trees), `grass` — grass cells cut short (`grass_changed`), `spores` where the client holds the world, `fires` — the forest fire's columns caught or gone out (`fire_changed`), `strike` — lightning within the screen's reach (`struck`; over the loop too: `rang` — a bell within its `bell.reach`, its
  minimap time `bell.call` only for the ringer and their team and its `bell.sound`, `Placed.rang`, `_on_rang`; `meteor` — a stone from the
  sky, its place told only to who sees it strike, `Meteorites.flew`, `_on_meteor`; `ball` — a ball kicked, to who
  holds the chunk it lay in: its cell, from where and how fast it goes, `Placed.kicked`, `_on_kicked`; it rolls by itself on
  each side, and where it came to rest goes as `prop_gone` and `prop`), then the
  missing chunks of the zone around the body by its screen (`Session.reach_for(who.view_half)`, not less than
  `Session.ZONE`; each ring walked by its border only, audit NET-3; once every chunk of the zone is sent the
  rings and the `_sent` sweep wait till the homes or the reach change, `_zone`/`_zone_full`, audit NET-107),
  the nearest first, `CHUNKS_PER_FLUSH` 2 per `flush` and only ready ones (`SHAPED`: the
  cells of a ready chunk are no longer changed by generation — the neighbours' trees have already grown into
  it), and `forget` for chunks farther than this zone + 4; `drops` — by `actions.drops_changed` and `who.laid`,
  through a socket with the list `world.drops[key]` and only for the chunks the client holds (a chunk sent
  carries its drops); `land` is looked at on a change of claims, squares, teams or skills, else every `LAND_EVERY` 1 s (NET-107); `taken` — only through a socket (through the loop the
  client listens to the rule itself); `ice_holes` — by `session.ice.changed` (and on entry), through a socket with the list
  `Ice.to_list` of the holes in the client's chunks, when it differs from the last told (`_holes_told`; the client checks
  it, `Ice.take_list`), through the loop empty (the world is the same).
  **The far land** (protocol versions 17 and 19, the rule of [NETWORK_SECURITY.md](../../security/NETWORK_SECURITY.md) «What the
  client sees»). Through a socket a client is told of what lies out of the chunks it holds (`_sent`) only where the
  things, vessels and land of its player and their team are; a stranger's come with their chunk, and once left behind stay
  in the client's copy, so on its map, as they were seen last (decision 244, the user's pick 1А). The camp of the start,
  nobody's, where everybody comes back to life, is told of like one's own (`Placed.of_start_camp`). Once all that is in a
  chunk is told, `seen` [key…] says so, a flush later (`_full_left` ends each chunk with its key, `_whole`; protocol version
  21): what the player's map remembered there of earlier visits gives way (`Seen`, [client.md](client.md)). Whose they are is their
  `by`, looked up in `_whose` (`_look_whose`): the player's number and their team's; `_tell_ours` tells what belongs to a
  teammate new among them. What the host built alone is by their number as well ([identity.md](identity.md) «The world's own
  character»), so it is on their map:
  - Things. On entry and when one is set down far off, the player's own and their team's (`_ours`): `Placed.far_record` —
    the item, its cell and turn, a sign's words, a dye, `by` for the compass; a cross is its dead player's (`put_grave`). One
    made anew there (`placed.removed`, then `placed.added`: a book taken off a shelf, a table laid) is told only if its far
    record changed (`_far_was`, `_far_events` at the flush). After a chunk is sent (`_came`) `_near_events` tells what
    stands in it in full (`Placed.record`, `props` with `first` false), at most `FULL_MOST` 32 a flush (some 3 ms of the
    client's frame on a PC), one that stores, a light and a ghost thing counted as `FULL_HEAVY` 4 of them, `FULL_GHOSTS` 4
    ghost cells as one (`FULL_JOINING` 512 till the first zone is whole), as each is when its turn comes, after all the
    other events of the flush. `_known` holds by chunk what the client knows of, true for one told in full and not changed
    since: it is not told again when the player comes back; a change of state (`prop_lit`, `prop_opened`, `prop_fuel`,
    `prop_water`, `prop_melt`, `chest`) out of the client's chunks only makes it false (`_near_thing`, audit NET-106), and
    one gone meanwhile is told as `prop_gone` when its chunk is sent again. On entry the things within the zone wait for
    its chunks (`_props_zone`), so each is built once.
  - The land claimed: `src/server/known_land.gd` (`KnownLand`) keeps the squares and the claims the client knows; a
    stranger's square is told, taken or given up, only in the client's chunks. A square lost to a stranger far off is told
    as nobody's.
  - Rafts and boats: `_boats` keeps where each known one was told to be. One is told of wherever it goes when it is the
    player's own or their team's (`by`, who launched it or rowed it last: `Vessels.launch`, `take_oars`; `NOBODY` in a world
    saved before is told to all till somebody rows it) or they sit in it, else only in the client's chunks: one that sails out of them goes off the
    map (`vessel_gone`), one left lying stays there till its chunk comes again (`_boat_events`).
  - Lights: only with their chunk, every time it is sent.
  - The blueprint: `plans` is empty, a chunk's ghosts go after it as `plan_cells` (`PLAN_PIECE` 64 cells at most) and
    `ghost_thing` in the same queue (`Plans.in_chunk`, the index `_chunk_cells`; `_queue_plan`, `_plan_piece`).
  - A vessel's cargo: once the vessel is in the client's chunks or the player sits in it (`_cargo`).
  - Animals: `animal` before the first `snap` entry of one that came within the zone (`_beasts`), `animal_gone` when it is
    `BEAST_LEFT` 2 chunks past it, so one standing on the edge does not come and go.
  - A forest fire's columns and the holes in the ice: only those in the client's chunks.

  **Strangers in the dark** (protocol version 20, decision 244, the user's picks 2026-12-22; the rule is `src/shared/game/player/sight.gd`,
  `Session.sight`, the same for every device and on every server, with PvP off too). On a night with no moon one away from
  any light is barely a shape on the screen, so the server tells of them only to those who could make them out.
  `Sight.sees(who, other, was, now)` says what another player is to one: `HIDDEN`, `SHAPE` (no name) or `NAMED`.
  - Named from any distance: one's own team, the two of a duel, and whoever stands in light or carries one: a fire, a lamp, a
    candle on a table, a torch in somebody's hand, a forest fire, lava and crystals (`_in_light`: within the share
    `FIRE_RING` or `LAMP_RING` of the light's reach in which one looks lit, with nothing solid but leaves in its way; looked
    for every `LOOK_EVERY` 0.25 s, and only while the sky is dark).
  - Out of the light: as far as the sky lets, `Clock.sky_light` (the sun, the moon by its phase and height, less under clouds:
    the brightness `Sky` draws by, so the rule and the picture agree). From `BRIGHT` 0.1 on (dusk, a moon) everybody is seen
    and named over the whole screen; below it both distances shrink evenly, to `DARK` 10 cells for a shape (`SNOW` 16 over
    snow) and `NAME` 4 for a name on a night with no moon, and to `CAVE` 4 deep under the ground (`Clock.depth_light`).
    Whoever is seen stays so for `KEEP` 2 cells more, so one on the edge does not flicker.
  - Whoever struck a player or a beast, or shot, is a shape for all in the zone for `REVEAL` 2 s (`WorldActions.attacked`),
    and one in a raft or a boat for as long as the vessel is told of: it would sail by itself otherwise.
  - A shape's `person` has an empty name and a number made up for this player alone (`_number`, from `ALIAS` 2³⁰ on); it is
    kept while the player sees or hears them, so `roster`, which has everybody's name and number, does not name them. What a
    request asks of another comes back through `player_told` (`Requests._told`, `_faced`): trading and duels need one known
    by name. Once named, `person` comes with their own number and the one they had, and the client's figure stays the same.
  - Nor may a shape be known for one seen before: how many strokes they made starts anywhere each time (`_work_of`), since
    when they do not look at the game is left out.
  - The same goes for all else that could name them or their place: `music_at` (music from the dark is heard from about there,
    by steps of `HEARD_STEP` 3 units), `crew` (only those seen), a stranger's vessel (`Vessels.ANOTHER` in place of whose),
    and `roster`'s «may be invited» of one who takes invitations only from those near.
  - A tame animal that goes with a stranger (within `BESIDE` 16 cells of them) is told of, with its steps, only to those
    who know who they are (`_with_unknown`); to the others it is gone as they are, else a hen in the dark would show its
    owner and `tame` name them. One told to stay is told of with its owner, as the things at their base are.
  - What stands between the two the server does not ask: the view turns, so one behind a wall must be told of in time. Their
    name is hidden there by the client ([character/body.md](../character/body.md)).
  - Still told: the cells one hidden digs or lays and the things they set down (with `by`), as the land itself changes for
    everybody; the sack and the cross of one who died, with their name; and what is said aloud: a chat line and a duel's
    end carry the names.
- `src/server/server.gd` — the server over the network, a chain of parts (`server_base.gd` the limits, `Peer`,
  `Account` and the fields ← `server_access.gd` access lists, roles, the security log ← `server_accounts.gd` kick,
  stop, a lost connection and lingering ← `server_mods.gd` mod reloads and files ← `server_commands.gd` the host's
  commands, chat, bots ← `server_handshake.gd` messages, the hello and the ask to be let in, refusals ← `server.gd`; callers preload
  `server.gd`): `listen()` on the config's port (`TCPServer`), `poll()`
  accepts links every frame (`WebSocketPeer.accept_stream`, the outgoing buffer `BUFFER` 4 MB for С3.2's
  chunks, the incoming `INBOUND` 256 KB; with no greeting no more than `PENDING_MAX` 16 links (the oldest silent one is
  closed to make room for a new one), from one address `PENDING_PER_ADDRESS` 4 except this machine's (a tunnel's
  all come from it); the WebSocket handshake within `HANDSHAKE_WAIT` 3 s; messages no more often than `MSG_RATE` 300 a second, the extra are not read, a flood
  `FLOOD_KICK` 3 s — disconnection with code 4003; `input` is counted apart, `INPUT_RATE` 120 a second, the extra
  let go unread and counted a quarter towards the flood, so a fast screen's moves never take a request's room,
  `Protocol.is_input` by the first bytes, audit 2026-12-03 NET-103; the requests of one connection take at most
  `WORK_SHARE` ¼ of the server's time, past that they wait for their turn, `_take_in_turn`, `_take_waiting`), before the welcome it reads only `hello` and, sealed, `enter` (anything else, or
  after `HELLO_WAIT` 10 s — closes with code 4000; a message without its seal's tag — with `CLOSE_SEAL` 4006, [identity.md](identity.md)), checks the version, the name (up to `NAME_MAX` 24 characters,
  `Protocol.clean_text`; not from `RESERVED_NAMES` and not taken by another key in the world), the password
  (its proof, in constant time; after `PASSWORD_TRIES` 8 wrong in a minute from an address, new players from there wait, a
  player the world knows gets in; this machine's — a tunnel's — count by the name tried, all of them up to
  `PASSWORD_TRIES_LOCAL` 40), no more than `NEW_PLAYERS` 10 new per minute from an address (this machine's
  `NEW_PLAYERS_LOCAL` 30), a player is let in again `REJOIN_BURST` 4 times, then once a `REJOIN_GAP` 2 s (each rejoin brings the whole
  join, NET-102), and the room (`_refusal`); those here when the server went over to another world
  (`moved_keys`, `ServerMain.renew`) count as known, so roles follow the players between the
  server's worlds (NET-105),
  makes an `Account` (number, name, key — the hash of the public half of their character's code, a `PlayerLink` with the start bag, the body at
  the start point `teleport` → the event `teleport`, home) or finds it by the key (the same player from another
  tab — the old link is closed with code 4002); the reply to `enter` goes **before** the entry events (the
  client learns who it is before the copies fill), to any other request the events go before the reply, as
  through the loop (`link.flush(0)`: what the request changed, without the world's stream and without searching the
  zone for chunks to send or forget, which only the frame's flush does, audit NET-3); `input` and requests — to the
  link; `flush()` after the tick — events to everyone. Every frame
  goes out through `_put`, which checks the buffer and `put_packet`: a frame the link cannot take (its 4 MB full)
  means a part of the world is lost for good, so the link is closed with `CLOSE_SLOW` 4005 and the game joins
  again (a log entry `slow`). While more than `STREAM_ROOM` 256 KB wait to go out to a player, `flush` gives
  `PlayerLink.flush(room)` no room: new chunks, the animals' and the people's snapshots wait, what changed (the bag,
  cells, props, the clock) goes; the chunks take the room by their bytes, so a phone on mobile data gets them at
  its link's pace (2026-11-27 audit NET-1). A player heard nothing from for `Protocol.DEAD_AFTER` 20 s (the
  client sends `ping` after `PING_EVERY` 5 s of its own silence) is closed with `CLOSE_SILENT` 4004 (a log entry
  `silent`), so a phone gone off the network starts its `LINGER` now, not minutes later; a link that does not
  answer a close within `CLOSE_GRACE` 3 s is dropped without one (audit NET-14). If the
  link breaks, the character waits `LINGER` 30 s (also after `bye`; on one's own land or one's team's — not at
  all: `linger_of`, `Territory.at_home`, the step Т4), then `leave()` from the session; its record as it left is
  kept for the next snapshot (`store.leave(a)`), which comes `ServerStore.SOON` 3 s after the save before at the
  earliest, with the world in the same frame (a thing between a chest and a bag is not doubled; no save per leave,
  audit NET-4); a key that is not among the characters in the world is looked up in the records kept and then in
  the save (`store.read_player`) — the player returns to their
  character with the same number even after a restart; `next_id` — from the save. The animals come with the
  first player (`session.start_wildlife`: they settle around people, without people they do not come,
  `Wildlife._spawn`). The host's commands `command(line)` → words to print: `who`, `say <words>` (into the chat
  to everyone from «Server»), `kick <name or number>` (the event `kick`, code 4001, the character leaves at
  once), `stop` (first `store.save`, then `stopping`: the port closed, code 1001 to all, `done()` when the links
  are closed), `help`; С5.3 (can be with `/`): `give <who> <item> [how many]` (the item by id, the end of the
  id or the title, `Character.give`), `tp <who> <x> <y> <z>` (cells) or `tp <who> <to whom>` (`teleport` →
  `teleport` to the client), `ban <who or name>` (the key and name, the player is put out), `unban <name>`,
  `bans`, `whitelist on|off|add <name>|remove <name>` (switching on puts those on the server into the list),
  `cheats off|host|listed|all|add <who>|remove <name>` — who may use «Testing» here (`may_cheat`, `Config.cheats`,
  [testing.md](testing.md)); a player named by a number is the one of that number, never one who took it for a
  name (`_find`);
  С6: `op <who>`, `deop <name>`, `hosts` — who may give commands in the chat; `security [kind or name]` — the
  security log (`flag`, `security_log`, [../security/ANTI_CHEAT.md](../../security/ANTI_CHEAT.md)); `kills [who]`,
  `stats [who]` — who killed whom and each player's numbers in fights (`FightLog`, its counts of steps refused and of the
  server's time noted by `_note_fighters`, [../territory/respawn-pvp.md](../territory/respawn-pvp.md)); `load` — how the
  server keeps up («The load» below); `reload` —
  reread the mods' data from disk (`reload_mods`, hot reload, decision 184: `Mods.rescan(true)` and
  `Session.reread`, to the players the line «The server reread the mods' data»; `mods_reread` reads the list
  of the files again and, when they changed, sends every player's game the event `mods`, decision 189). The rights are one table
  `COMMANDS` with roles (`role_of` by the key: a host by `op`, the owner — who made the server in the game or was handed
  the role by `owner <who>`, the terminal): `op`, `deop`, `owner`, `cheats`, `stop` — to the owner and the terminal
  ([../security/COMMAND_PERMISSIONS.md](../../security/COMMAND_PERMISSIONS.md)). Who may enter — `access`
  (`banned_keys` key → name, `banned_names`, `listed_only`, `listed`, `listed_keys` name → the key with which
  the listed name came first, `hosts`, `owners` (one, `owner_named` once the role was handed over), `authors` and `cheaters` key → name; names in lower case; `retired` the codes given up,
  [identity.md](identity.md)), kept in the world's save
  `access.json` (`ServerStore.read_access`/`write_access`, read at start by `load_access`; moving to another
  world, `ServerMain._swap_world` carries every list over and writes them into the new world's `access.json`); the refusal of
  `enter` — `banned` or `list` (the words on the client: «The server's host has blocked you», «The server lets
  in only its own…»). In the «Create a server» window the same commands are a field under the log. The log is
  the lines `lines`, the scene prints them with the time.
- `src/server/content_host.gd` — what the server gives of its mods' files (decision 189, `Server.content`):
  the list of the files its world plays with (`ModFiles.of_set`: every YAML under `content/`, the pictures and
  sounds of the world's bundles and of their mods), the hash that names them (`digest`), the list packed for
  the wire (`packed`), read at `listen()` and again by `read()` (the host's `reload`, `Server.mods_reread`). At
  `enter` the server compares the game's hash with its own: another one — the refusal `mods`, the link stays
  open without a character (`Peer.fetching`, up to `FETCH_LIFE` 60 s plus the files' size at `FETCH_SLOWEST` 16 KB/s and never past `FETCH_WAIT` 900 s, `FETCH_IDLE` 30 s asking for no piece — the list asked again and an `enter` said again do not count, NET-104 — `FETCHING_MAX` 32 such links, `FETCHING_PER_ADDRESS` 4 from one address but this machine's) and takes only `mod_list`, `mod_files`
  and another `enter` (`Server._mods_asked`; the same two events are taken from a player in the world after a
  reload). Files go by pieces of `PIECE` 96 KB (several small files in one message, YAML packed with zstd), to
  each link no faster than `RATE` 2 MB a second and not while it has `BUFFERED_MAX` 512 KB waiting
  (`pieces`, called from `Server.poll`; `Feed` — one link's queue); a link gets the list `LISTS_MAX` 8 times at
  most, `ASK_MAX` 256 hashes in a message, `QUEUE_MAX` in the queue, bytes `SENT_MAX` 3 times the set's size. A
  file that is not what it was when the list was read is not sent (`changed`: the server's log tells the host
  to `reload`); a file the server cannot read (a picture in a phone's build is there only as imported) comes
  as a piece with the size -1. Files may be put over the mods' own (`ContentHost.over`, of the process: path →
  file; the test mod): the list names them, they are given like any other, and the server reads its own data
  through `table()` (`Server.mods_over` → `Content.serve`, `Mods.rescan`, the players' games are told).
- `src/server/server_main.gd` — the root of `scenes/server.tscn`, a server from the terminal: `godot --headless
  --path . -- --server [--port N] [--world <folder>] [--seed N] [--players N] [--password <word>]
  [--config <file>] [--tunnel] [--real-weather]` (from a PC build — `Cloeverden.console.exe --headless --
  --server` on Windows, a wrapper shows the log in the terminal, or `./Cloeverden.x86_64 --headless -- --server`
  on Linux; the builds are the newest release, [testing.md](../testing.md)); `main.gd` on `--server` first
  thing goes to this scene by a string path (`change_scene_to_file`, deferred: in `_ready` the tree is busy),
  having built nothing of the client. It opens the world like the game: a save under `user://saves` (bundles
  `Mods.of_world`, materials `Mat.remap`, the clock `sky`, things `placed`; a save whose bundles are not all
  here, `Mods.missing`, is refused; an unreadable `world.json` opens `world.json.bak`, and with neither readable
  the world is refused and its folder left untouched, `WorldStore.open_world`) or a new world by seed and
  settings (the config's bundles or all, `Mods.resolve`; `--seed -1` the test world, `--seed -2` the demo
  world); makes the ground within `SPAWN_REACH` 2 chunks around
  the guess of the start (the generator's, or the start the save keeps, `Session.start_kept`; `Session.make_chunk`), finds
  the start (`WorldGen.find_spawn`), in a new world puts
  a camp (`Placed.start_camp`, the test world's things), hangs the server node `runner.gd` (`pausable = false`,
  `playing`), listens. In the frame: the server node did the tick → the console's lines → `server.poll()` →
  `server.flush()`; after `stop` it waits for the links to close up to `STOP_WAIT` 1 s and exits
  (`quit_on_stop = false` in a test); a server that could not start exits with `START_FAILED` 2, a stop with 0.
  Before it reads the world it asks whether somebody on this computer plays it and holds it from then on (`_hold_world`,
  [apart.md](apart.md)); finding the mark of a run before (`RunMark`), it says in its log (and so in its window) that the
  last run was cut short and when the world was last saved; the mark goes on a stop and when the game closes
  (`_exit_tree`), and with the old world on `renew`. `Engine.max_fps` `FPS` 60; `run/flush_stdout_on_print` in
  `project.godot`, so that the log through a pipe goes at once. Saving — `ServerStore` (unless `--no-save`): at
  start it removes what an interrupted save left unwritten, in the frame `saves.update`. With `config.tunnel`
  after `listen` — `open_tunnel()` (`Tunnel`), in the frame `tunnel.poll()`: the address and link into the log
  («from the internet», «link for friends») or «tunnel: <why not>»; `close_tunnel()` in `_quit` and
  `_exit_tree`.
- `src/server/server_store.gd` — the server's saving (С4) in the world's folder, like the game's (`WorldStore`:
  a single-player world is opened by the server and vice versa; `players/local.json` is the record of the one whose world
  it is in both, `own`, [identity.md](identity.md) «The world's own character»). Every `every` seconds (`Config.autosave`, 10 s), soon after a leave (`leave`, `SOON`), on `stop`
  and in `save()`: a snapshot in one frame of what changed — the changed chunks (`WorldData.unsaved`), `world.json`
  (only when a part of it but the clock — `CLOCK_PARTS` — changed, or `WORLD_EVERY` 60 s after it was last
  written, or on stop, `save(server, true)`; without indents; joined from the JSON text of its parts, each part
  stringified again only when its data's hash changed, each placed thing only when its dictionary's hash or its
  chest's `Inventory.stamp` changed; `WorldText` in `src/shared/world/world_text.gd`, shared with single player's
  save; audit NET-4, DATA-103), the records of the players that changed since the save
  before (online and those who left) — `world.json` (the seed,
  settings, bundles, materials, the clock, things with the chests' contents, `next_player`) and the record of
  each player in the world `players/<the first 32 characters of the hash in their key>.json` (number, name, the body's place,
  bag, strength, character, knowledge, the queue, which goes on without its player
  ([`AwayWork`](../crafting/workshop.md)) — the sections as in `save_game.gd`), everything first
  beside (`.tmp`), then, only when every write went well, moved into place together (`SaveWriter`,
  `WorldStore.move_all`), `world.json` last and the one before it kept as
  `world.json.bak` (audit NET-15); there is no gap between the parts of a tick, so a thing from a chest is in a
  bag or in a chest, not in both. The frame only takes the snapshot (chunks packed into bytes, the records and
  `world.json`'s parts as text); the files are written and moved by a worker thread where the build has threads
  (`SaveWriter`, optimization row 17: the autosave's frame ~7-9 → ~0.6 ms here with 9 chunks and 3k things, the
  `texts_of` pass over the things stays in it), ended by the next `update` (`_land`; `settle()` waits for it, a
  save on stop or pause waits and writes at once). If writing fails — the `.tmp` are removed, the old files are
  whole, the chunks stay unsaved for the next save, the failure is logged and counted (`failed`, shown by
  `who`); an interrupted save leaves `.tmp`, which `clean()` removes at start (`WorldStore.remove_beside`). `read_player(key)`, `restore(link, record)` (the
  sections, `workshop.settle`, `teleport`). Ctrl+C on Linux ends the process at once (the engine does not tell
  the script): the time since the last save is lost, the save itself is whole; the right way is `stop`.
- `ServerMain.apply_settings(values)` — the settings changed while a server made in the game runs (its window's «Settings»): players, autosave, day length, real weather, the message of the day, the rules; at once and into `server.cfg`.
- What the server tells of itself (`Server.facts`: in the home network, and to one who asks before the hello, `_tell_about`) and its message of the day (`Config.motd`, the command `motd`) — [server-facts.md](server-facts.md).
- `src/server/config.gd` — the server's settings: `user://server.cfg` (the sections `server`: title, motd (`--motd <text>`), port 7777,
  players 8, password, bind (`--bind <address>`, `*` all of this computer's), autosave 10, save; `world`: folder, seed, WorldGen settings (`start` — the biome everyone starts in — by its id, `"biomes:taiga"`, or its
  number), mods; `rules`: the
  keys of `Rules.to_dict` over the defaults, `Rules.of(config.rules)`, for example `territory_decay`), over it —
  the arguments (`--autosave <seconds>`, `--backup-every`, `--backup-keep`, `--restore` — «the copies of the world» below —, `--no-save` — do not save the world; С7: `tunnel`, `cloudflared` —
  `--tunnel`, `--no-tunnel`, `--cloudflared <file>`, `tunnel_fetch` — `--tunnel-fetch`; `lan` — `--no-lan`: not found by the games of the home network,
  [lan.md](lan.md); `real_weather` — `--real-weather`, `--no-real-weather`:
  the weather from outside where the server is, `src/server/real_weather.gd`,
  [time-weather.md](../time-weather.md)); `real_time`, `real_season` — `--real-time`, `--no-real-time`,
  `--real-season`, `--no-real-season`: the time of day and the season by the server's clock and calendar
  (`Clock.real_time`, `Clock.real_season`; the switches «Real time», «Real season» of «Create a server»); `day_minutes` — `--day-minutes N`: the length of a day in minutes, 40 as
  in the game by default (`Config.day_speed` → `Clock.time_speed` when the world opens; «Create a server» takes
  it from the «Settings» tab, and while a server has never been created — the host's «Length of a day»; the
  cheats' «Time speed» is a multiplier on it); `cheats` — `--cheats off|host|listed|all`: who may use «Testing» here
  ([testing.md](testing.md)), nobody by default, everyone with `--playtest`; `keep(key)` writes one setting a command
  changed into the file read, without this run's arguments, `keep_all(keys)` those the server's window changed (both change
  only those lines: the host's comments stay, `_with`; `write`, the window's «Create a server», lays the whole file out anew); `death_loss` — `--death nothing|bag|all`: what a death takes
  (`Rules.death_loss`, kept in `rules`; [../character/rules.md](../character/rules.md)); `season_days` — `--season-days N`: the days of a season, 1..91, 14
  by default (`Clock.season_days`, the host's «Season length» likewise) of the command line (`take_args`; `--config` is read first);
  `wait_empty` — `--no-wait-empty`, `--wait-empty`: the session stands still while nobody is in the world, by default
  (`Runner.waiting`; the window's «World waits for players»); `--no-console`: the terminal is not read (a server the game
  starts apart from itself); written by the game alone: `owner` — who its player is to a server, all of
  `ServerLink.own_keys` — and `apart`, the window's switch; `shown()` — the settings the window shows, `take(values)` puts
  them in;
  `world_path()` — the save's folder: a name under `WorldStore.root`, a path or the folder of a seed and
  settings (`WorldStore.world_dir`). The «Create a server» window (С5) writes the same file.
- `src/shared/world/run_mark.gd` — the mark «a run is going» (backlog 2п item 2): `running.json` in the world's save
  folder (`started`, `build`, `pid`, on a computer the door of the process too, [apart.md](apart.md)), written by
  `begin(build, more)`, which gives the mark of the run before in `found` (empty when that run stopped as it should),
  removed by `end()` (a mark of another process stays). A left mark means a crash, a killed process or a phone app closed
  by the system. Whether the marked process still runs its number cannot tell (on Linux the engine can ask only of its
  children; process numbers repeat): its door is asked.
- `src/server/host_door.gd` — what a server of its own answers the game of this computer at the door of its world: how it
  stands, for the menu and the window, a command, other settings, who the host is, the hands and bars of the host's own
  character ([apart.md](apart.md)).
- `assets/pc/server.example.cfg` — every setting with what it does and its default, in both PC builds; a new setting goes
  there too (`server_config_test` compares). Its `[world]` is what «New world» gives (`Settings.DEFAULTS` `world_*`): a server
  takes the same for what its file leaves out (`WorldOptions.NEW_SETTINGS`), and `Config.world_of` finds the world made
  before, when the settings left out meant the land of the first versions or were not there yet. `assets/pc/Dockerfile`, in the
  Linux build — the server in a container: commands through the pipe `/tmp/commands`, a signal (`docker stop`) becomes
  `stop`. The host's guide: [SERVER.md](../../SERVER.md).
- The release's start scripts `assets/pc/run-server.sh` (Linux) and `run-server.bat` (Windows), put beside the
  game by the `pc` job: they run `--headless --log-file logs/server.log -- --server <options>`, keep the
  `KEEP_LOGS` 5 runs before as `logs/server.N.log`, note each start and crash in `logs/restarts.log` and start
  a crashed server again after `RESTART_WAIT` 5 s; exit 0 (a stop) and 2 (`START_FAILED`) end them, and so do
  `QUICK_TRIES` 5 crashes in a row each within `QUICK_SECONDS` 60 s of the start. Tested without Godot by
  `tests/run_server_script_test.sh` (the `lint` job).
- `src/server/tunnel.gd` — access from the internet (С7, decision 153 6Б; 2п item 4, decision 227): `start(port, path)` runs
  `cloudflared tunnel --no-autoupdate --url http://localhost:<port>` (`OS.execute_with_pipe`, not blocking;
  `find`: the given path, beside the executable, the one downloaded, then `which`/`where`), `poll()` reads its output (it writes
  the address to stderr) and looks for `https://<words>.trycloudflare.com` (`url_in` → `wss://…`), given out once
  cloudflared says it is connected (`CONNECTED`) or 10 s later; `link()` — the game page `PAGE` with `?server=`;
  `stop()` — `OS.kill`. A quick tunnel with no account: the address is new on every start. `state`: `missing` (no program and no
  word of the host's to download it), `fetching`, `starting`, `up`, `again`. The process ended, no address within 60 s, or
  «Unauthorized:» as its last word for 30 s (Cloudflare forgets the tunnel of a computer that slept, and cloudflared
  asks for it for ever): it is killed and raised again after `WAITS` (3 s to 5 min), with another address (`links` counts them).
  `told()` goes to the window, through the door too; `ServerLink.tunnel_news` has the HUD tell the host of a new link.
- `src/server/tunnel_fetch.gd` (`TunnelFetch`) — downloads cloudflared into `user://cloudflared` when `tunnel_fetch` is set (the
  window asks, `tunnel_ask.gd`; `--tunnel-fetch` in a terminal): the newest release by GitHub's API, only from
  `github.com/cloudflare/cloudflared/releases/download/`, kept only when its SHA-256 is the one GitHub tells; anew when the
  copy is over 180 days old (Cloudflare supports a version for a year). Windows and Linux; nothing on Android (Google Play's rules).
- `src/shared/world/world_backups.gd` (`WorldBackups`, `ServerStore.backups`) — **the copies of the world** (backlog 2п item 3,
  decision 227): a folder a copy in the world's own `backups/`, named by when it was made (UTC), with `world.json`, the
  changed chunks, the players' records and `access.json` as they lie on the disk, and `backup.json` (when, why, the day of
  the world, `Clock.ran`, the bytes). The explored map is left out: it is a player's memory, not the world. Single player keeps copies in the same folder ([../saving.md](../saving.md) «Copies of
  one's own worlds»): each side counts and removes only its own (`game` in `backup.json`). A folder and not
  a zip: Godot's `ZIPReader` looks for each file from the zip's start (30 s for 5,000 chunks), and a host can put the files back by hand.
  When: `backup_every` (24 h by default; `--backup-every off|start|<hours>`) once the newest is that old, asked every 5 s and as the server
  starts, or at each start (not within 10 minutes of the newest: a server that crashes again and again would push the good
  ones out), never when the world has not been played since (`Clock.ran`), or at the host's ask; `backup_keep` (7,
  `--backup-keep N`) of them stay, the oldest go once the new one is whole. The one at a start is of the files as the last run
  left them; any other comes right after a save. A worker thread copies, no save is written meanwhile (`ServerStore.update`),
  and one that must be (a stop) cuts the copying off (`settle`, `stop`), to be made anew. Commands (the owner's): `backup`, `backups`,
  `restore <number or name>`; the window's page «World backups» (`src/client/ui/server/backups_page.gd`, told by
  `ServerMain.backups_told`, of a server apart by `HostDoor`).
  Going back (`ServerMain.restore`): the players are put out with `CLOSE_RENEW` as by `renew`, the world is saved and copied
  («before»), the copy is laid out in `restoring/` and takes its place (`WorldStore.mend`: chunks and players whole, `world.json`
  last, `summary.json` and `world.json.bak` gone; a stop in the middle is ended by whoever opens the world next), and the
  world is opened again; the bans and the lists stay those of now. `--server --restore <number or name>` does it without starting
  the server, for a world whose save cannot be read, and ends (code 0, so the start scripts do not run it again).
- `src/server/server_load.gd` (`ServerLoad`, `ServerMain.meter`) — **the load** (backlog 2п item 5, decision 227): how the
  server keeps up. The scene tells it of each tick (`note`) with `Runner.took_us`, to which it adds three steps of its own,
  `requests` (`server.poll`), `sending` (`server.flush`) and `saving` (`saves.update`); all are in `STEPS`. The load is what
  they took over the time that went by: at 1 the server does nothing else and falls behind; of a server made in the game the
  game's own work is none of it. Kept are the last `NOW` 10 s by step, the last `KEPT` 300 s one by one (the share, the
  longest tick, the longest time between two) and the last `SLOW_KEPT` 5 long ticks. After a sleep (`ASLEEP_US` 2 s with no
  tick and little work: a phone's game put aside) the last 10 s are counted anew, or the server would seem to fall behind
  just as its host looks. The meter costs ~3 µs a tick here. A tick of `SLOW_US` 50 ms (the others'
  places go to a player that often, `Server.PEOPLE_EVERY`, so a longer one is seen) goes into the journal at once with the
  parts of it that took a tenth or more: «slow tick: 132 ms (world 74, wildlife 31, players 14)», and the kind of the player's message that did (`Server.slowest`): «…; dig 80»; those within `SLOW_EVERY`
  30 s after it are counted and told in one line. Every `KEPT` seconds with somebody in the world the journal gets `words`,
  which the command `load` says too: the load now, on average and at most, the ticks a second, the load by step, the pings,
  the traffic, the memory, the world held, the saves. `told()` is the same for the window's page «Server load»
  ([../ui/screens.md](../ui/screens.md)); a server apart from the game tells it through its door ([apart.md](apart.md)).
  What a player costs is `Account.sent` and `Account.spent` (what they asked for and what was sent to them); a player's ping
  is measured by their own game and comes with the request `time` ([protocol.md](protocol.md)): no rule goes by it. The
  memory is `VmRSS` of `/proc/self/status`, opened by way of `user://` (the Android app opens every other path through its
  storage, which has no such file); on Windows, which does not tell it, the computer's free memory is shown. Every
  night `tools/long_server.py` asks for `load` with 4, 8 and 16 players in the world ([the nightly
  run](../../testing/CI_PIPELINE.md#the-nightly-run)).
- `src/server/console.gd` — the terminal: a thread reads stdin (`OS.read_buffer_from_stdin`: reading blocks;
  an empty buffer is the end of input, and not an empty line — in `read_string_from_stdin` they cannot be told
  apart), a byte at a time but on Windows: elsewhere a read ends only when it has all it asked for, so with room for 4096
  a command was done 4096 letters later; on Windows it gives the line typed and zeros after it, which are cut.
  `lines()` gives the lines, after `stop` or the end of input the thread ends and `stop()` joins it; a
  server stopped otherwise exits with the thread in reading (the engine writes about it at exit, harmless). It
  does not start with no stdin (`OS.get_stdin_type()`) and in tests (`config.console`).
