# The client side of the net

Part of [Protocol and server](../network.md). The connection, the copy of the world, mod files, the server inside the game, the link to a server.

- `src/client/net/connection.gd` — the client's side: `request(kind, args)` → `Reply` (`done`, `value`,
  `then(cb)` calls at once if the reply is already there), `receive(bytes)`, the counters `sent_bytes`,
  `received_bytes`, `coding_us`, `pending()`. The transport is a `Callable` that returns the reply's bytes at
  once (the loop) or `null` (a socket: the replies come through `receive`).
- `src/client/net/remote_gen.gd` (extends `world_gen.gd`) — the copy of the generator through a socket: the
  layout of the ground by the seed and the server's settings as its own (biomes, the map, where the animals
  live), but it generates nothing: `saved` — itself, a chunk's record from `chunk` (`take_chunk`, `packs`;
  one that would break off the restore or the mesher is not taken, `_fits`) is
  restored by the generator's work like a saved chunk (`start` only `TERRAIN` and only for those sent; the
  chunk is `SHAPED` at once; `cells` and `drops` that come for a chunk sent but not restored yet wait in
  `held` (`hold_cell`, `hold_drops`) and go in after its record, which would lay the old ones over them), `needed` — the chunk and its neighbours by 1 are sent (the mesher reads their
  cells at the edges; the visibility zone through a socket — `ZONE` − 1); what the session does through the
  loop (`Main.world_maker`): `make_chunk` (at once, the loading screen), `make_chunks(near_us, far_us)` (the
  nearest to `home` first within the frame's budget), `forget_far` is empty (the server forgets: `forget` →
  `forget` + `ChunkStreamer.unload_chunk`), `take_work` («restore»), `gen_us`; a chunk sent
  anew is restored in place and the signal `changed` rebuilds its mesh (`remesh_chunk`). The cells `cells`
  are set by `Mirror` straight into the world's copy, giving `actions.cell_changed` once per column, from its
  lowest cell (as the server does at its side after a felling); `taken` → `actions.taken`; `drops` with a list
  → `world.drops`. The server's materials in another order — `material_map` (`Mat.remap`), as with a save.
- `src/client/net/server_time.gd` — the server's clock as the client reads it (`Protocol.TIME` timed; the quickest of
  the last 8 answers gives the offset); `Instruments.clock` starts the melodies heard by it ([audio.md](../audio.md)).
  `ping()` — the middle of the last 3 answers' times, told to the server with the next question; `ping_now()` — the same, or how long
  the question asked now waits already: the mark by the clock (`LinkMark`, [hud.md](../ui/hud.md)) and «Copy all» show it.
- `src/client/net/socket.gd` — the client's socket to a server over the network: `WebSocketPeer` as the
  `Connection`'s transport (`net`; the replies come later, through `Reply.then`), `open(ws://…)`, `hello(key, name,
  password…)` — the first request, the seal by the server's answer and `enter` ([identity.md](identity.md); what else is
  sent before the seal waits in a queue), `poll()` every frame
  (`opened`, incoming into `net.receive`, `closed(code, reason)` and `ended` / `close_code` / `close_reason`:
  −1 and "" — the link is lost or there is no server), `leave()` — `bye` and closing. Once `watch()`ed (the welcome
  came, `ServerLink._on_welcome`) it sends `ping` after `Protocol.PING_EVERY` 5 s of its own silence and takes the
  link for lost (`closed(-1)`) after `DEAD_AFTER` 20 s of the server's. A link lost while playing (`ServerLink.lost`:
  no code, 1006, the server's 4004 silent, 4005 too slow or 4006 a wrong tag) is joined again by itself for `REJOIN_LOST`
  30 s under «Связь потеряна, подключаемся снова…», the way a server's world move (`CLOSE_RENEW`) is (2026-11-27
  audit NET-14). The game itself plays through it (`game.link.join_url`) and the `server_test` bots enter by it.
- `src/client/net/updates.gd` — a newer build for «What's new»: a build of main (not `dev`, not a PR's `+pr`)
  asks for `latest.json` beside the web build (`tools/build_info.py --latest`) `WAIT` 3 s after the menu shows,
  once a run, quietly offline; a build whose PR merged later than this one's is newer (`latest`: the menu's dot,
  until «What's new» is opened: `unseen`, `see`). Till the answer, or till there is none (signal `answered`), it is
  `asking`: a throbber in the dot's place and on the page (`busy`, also while `update` loads the new page); a menu gone
  before that leaves the asking to the next one. `note_run` keeps this and the build run before in `user://versions.cfg` (`before`,
  `is_new`); `coming` — the changes the newer build brings; `update` brings the new page and the changed
  parts of the game's pack into the browser (`tools/web_cache.js`) and loads the page anew, else opens the latest release's APK, Windows or Linux file.
- `src/client/net/mod_fetch.gd` — the game's side of the mods' files (decision 189): `begin(connection, hash,
  bundles)` finds where each file of the server's set is on this device (`plan`: the game's own file when its
  hash is the same, the built-in copy's, one kept from a server before), asks for the list (unless the set is
  kept) and for the files that are nowhere, puts the pieces together, checks each file (its hash,
  `ModFiles.may_be`) and keeps it (`ModCache`); `finished(ok)` with `table` (a path inside `content/` → the file
  that holds it) for `Content.serve`. More than `ASK_ABOVE` 50 MB waits for the player's yes (`state` «ask»,
  `allow`); a server quiet for `STALL` 20 s fails the taking. `src/client/net/mod_cache.gd` — the files kept on
  the device: `user://mod_cache/<hash>.<ext>`, the lists of the last `SETS_KEPT` 8 sets in `sets/`, `used.json`
  (when each was last used), `trim` past `LIMIT` 200 MB (the longest unused first, never a file of the set
  played), `clear` («Settings» → «Other» → «Clear server data»).
- `src/client/net/local_host.gd` — the server inside the game: the only place where the client loads
  `src/server/`; `LocalHost.new(session, get_tree().root)` puts the server node `src/server/runner.gd` under the
  tree's root and under it `real_weather` (`src/server/real_weather.gd` on the session's clock, switched on by
  `Settings.apply` by the setting «Weather»; without a root — tests — there are no nodes, the test steps the
  session), `stop()` takes it off the tree and frees it (Main calls it in `_exit_tree`); `join(id)` makes a
  `PlayerLink` in the session and gives a `Connection`; `deliver(bytes)` passes a message through the link and
  returns the events and the reply; `flush(net)` after the tick; `player` and `workshop` — the server objects
  which, before С4/С5, saving and the «Testing» page go to directly. The server node — [session.md](../session.md).
- `src/client/net/mirror.gd` — the copies on the client: listens to `Connection.event` and hands out the events
  to `game.character` (`take`, `take_vitals`, `say`, `teleport`), `game.workshop` (`take`, `take_knowledge`,
  `made`), `game.props.show_drops`, `game.player.body.knock` / `nudge` (`push`), `game.placed` (`take_all`,
  `take_props` (a piece; the first clears the copy), `take_prop`, `take_gone`, `take_lit`, `take_chest`), `game.clock` (`from_snapshot`), `game.wildlife`
  (`take_born`, `take_gone`, `take_snap`, `take_step`), `game.others` (`take_people`, `take_gone`; a player known by name
  only now, a shape in the dark or music out of it before, goes on under their own number: `_known_as` for the copies
  here, `known_as` of `others`, `instruments` and `controls`, for a weapon's aim);
  `send_input()` sends the body, hands, screen, «on the ground» and the hands' work (the half-size of the low
  viewport in world units plus `SEEN_MARGIN` 4, along `PixelView.right`) every frame (`tick_input`: at most once
  in `INPUT_EVERY_MS` 16 ms, audit 2026-12-03 NET-103; a frame the body jumped in goes at once, `input_due`, or
  the server missed jumps in the air and threw the body back) and before every request
  (`Connection.sending`), only if something changed (the hands are copied: the array from `controls.hands`
  shares data with it and would not differ).
- `src/client/net/remote_placed.gd` (extends `placed.gd`) — the copy of the things on cells: the same records
  `things`, `chest_items`, the signals `added` / `removed` / `lit_changed`; takes the cells of things
  (`world.blockers`, in the loop — the same as the server's) and changes nothing in the world (`_forget`, not
  `_remove`: with no `note_edit`); the copy's chest is an `Inventory` that `chest` fills by `from_dict` (the bag
  window listens to its `changed`). Over a socket a thing of the player's own or their team's out of the client's chunks is
  known from afar (`Placed.far_record`: a chest is empty, a fire out, a door shut), and told in full after its chunk:
  `_take` finds it by its cell and item (`_known`) and fills it in place (`_fill`: the same record, the same `Inventory`),
  then the signal `renewed` once when anything differs: `SignLabels`, `FireShadows` and the HUD's marks look at it again.
  A stranger's comes with its chunk. Either waits in `Props._renewed` to be drawn (`_follow_renewed`, `REDRESS_US` 2 ms a
  frame, a longer one made up for by the frames after it; a base of a hundred kinds of things would stop the game
  otherwise): its model, then its meshes, their faces laid out in a worker thread where the game has them
  (`PropMeshes.ready`), one a frame in the browser; behind the loading screen all at once, ghost things the same way
  (`PlanThings._waiting`). `still` says that what comes now came with its land, so it does not drop, sound or land (`Props._arrive`). On
  `forget` the lights of the chunk go (`forget_chunk`), its blueprint (`Plans.forget_chunk`; `more_out_of_sight` keeps
  «The blueprint is built» from being said while the rest of it is only out of sight) and its forest fire
  (`Effects.forget_fire`); the things stay for the map as they were last seen, till the connection ends: from visit to
  visit `Seen` below remembers them. `remote_clock.gd` (extends `clock.gd`) — the clock's copy: `from_snapshot`
  once per 0.25 s, between snapshots `advance(delta)` runs the time of day itself (the sun moves every frame),
  `step` is empty; the season, the weather and its strengths — only from snapshots. `remote_wildlife.gd` — the
  animals' copy: its own `Animal` (number, kind, place, `lift`, `facing`, `flying`, `perched`, `moving`, `hop`,
  `left`, `near`, `state`, `tint`, `frame`, `fresh`, `aloft()`), the same signals `born` / `gone` / `stepped`;
  `fresh` is set by `snap`, `creatures.gd` takes it off when it has set the picture. With `smooth` (always now:
  over a socket ~10 snapshots a second, from the server inside the game 20) an animal glides from where it is
  drawn to the snapshot's place over the time between the last two, `glide(delta)` each frame on the frames'
  own clock. `take_tame` keeps whose a tame one is and how it is kept. `remote_actions.gd` (extends
  `world_actions.gd`) — in another's world the rules that name what the action button would do, over these copies.
- `src/client/game/seen.gd` (`Seen`) — what the player saw of strangers on earlier visits, for the maps alone (decision
  245, queue 2ю item 3): the things with their signs' words, the squares of land with their owner's colour, the boats, each
  by chunk. The server says nothing of a stranger's base when the player comes in far from it ([server.md](server.md) «The far
  land»), so without this it would be gone from the map at every join. The maps draw it under what is told now
  (`Minimap.seen`: `shown`, `boats_left`, `color_at`, `_draw_seen_land`); nothing of it stands in the world. Once the
  server has told a chunk whole (`seen`, `Mirror` → `take_told`), what was remembered there goes: the copies know it as it
  is, so what was taken away meanwhile leaves the map only when the player comes by. The chunks told whole are looked at
  for the next visit, one a frame when something in them changed (`step`) and the rest when the map is written (`pack`).
  The player's own things are left out, being told wherever they are, and a teammate's are kept but not drawn (`_ours`: the
  team may part). At most 4096 things, 8192 squares and 256 boats; the places not come by for the longest go first. A file
  is checked word by word (`take`). `MapKeeper` keeps it ([saving.md](../saving.md)).
- `src/client/game/creatures.gd`, `props.gd`, `fire_shadows.gd`, `voices.gd`, `sky.gd`, the HUD, the sounds —
  read the copies as they read the rules; the save is put into the server's session by
  `save.restore_world()` (`Session.from_saved`, [saving.md](../saving.md)); the «Testing» page (`settings.gd`:
  season, weather, hour, time speed) writes into `session.clock` — before С5.
- `src/client/game/character.gd` — the copy of the player's character: it does not run the rules (`update`
  only sets the player after `go_to_column`), takes the bag, strength, death and home from `you`/`vitals`,
  death hides the player (`_fell`) and resets the save; it remains `who` for what the client reads from the
  rules itself (the cursor preview, `useful`, `front_choice`). In a world of one's own those are the session's own rules,
  so it has the player's number too (`id`, `ServerLink.my_id`): by it they tell whose the land and the animals are
  (`save_test` `_own_number`). `src/client/net/remote_workshop.gd` — the
  workshop's copy: the queue and pause from `shop`, knowledge from `knowledge`, it learns and does nothing
  itself.
- One's own server from the PC menu (С5.2): `LocalHost.host(values, root, own_keys)` makes the same node as a server from
  the terminal (`server_main.gd` with `hosted`: the settings are given, not read, and who the player of this game is to a
  server, `ServerLink.own_keys`, so that they come in to the world's own character, [identity.md](identity.md); `start()` at once — the
  world is open, the bundles on, the port listened to; the node under the tree's root survives scene restarts,
  `PROCESS_MODE_ALWAYS`, with no frame limit and no terminal, `log_lines` for the window, the signal
  `stopped`; `failed` — why it did not start, «Port N is busy»), writes the settings to `user://server.cfg`.
  `ServerLink.host_server` puts the settings in `ServerLink.host_ask` and restarts the scene; the new scene in `_ready`
  before everything (`start_hosting`) makes the server (`ServerLink.hosted`) and enters it as a client by `ws://127.0.0.1:port` with
  its bundles (`pending_mods`), the menu opens the server's window; `stop_server` — `stop` (saves the world),
  on `stopped` the node is freed and the scene is one's own world. While the server runs, the closing of the
  socket by it is not counted as a failed login (`ServerLink.server_stopping`).
- One's own server apart from the game, a process without a window ([apart.md](apart.md)): `ServerLink.host_apart` has
  `LocalHost.launch` start it and joins it once it listens, `join_apart` goes into it, `join_through` when a world asked
  for in single player turns out to be on it, `hand_over` gives it the world of the server made in the game as the game
  closes, `renew_apart` starts it again from this version of the game. `src/client/net/apart_server.gd` is the game's view
  of it.
- `src/client/net/server_link.gd` (`game.link`, made with the Main node) — the way onto a server through a socket, apart from the scene `main.gd` builds; what lives over a scene restart is static in it (`join_url` from the static `ServerLink.join` — set by the «Join» screen
  (`join_server`, a scene restart) or `--join <url>` with `--name`, `--password` at the first start; a test
  sets `join_url` itself; `leave_server` clears `join`, and the next start is one's own world; on the web
  `?server=` only opens «Join» with the address, `ServerLink.offered`; with `--bot` the game plays itself —
  `src/client/input/pilot/bot.gd`, below): `open` from `Main._ready` — the socket, `hello` with this device's key
  (`src/client/net/player_key.gd`, [identity.md](identity.md); a browser makes the first one in the background, `wait_welcome` asks
  again meanwhile) and the code of the character (`player_code.gd`), `src/client/net/server_list.gd` (`user://servers.cfg` — recent servers with the title from
  the welcome (`title`), by which codes each met this device's characters (`met`), what each of them had there when they left (`life`: the day of their life and the skills together, for «Join»; written with the map, `MapKeeper.flush` → `ServerLink.keep_life`, kept for 32 servers, and as a quick tunnel has a new address at each start, one is found there by its name too), where the one who plays was last (`set_last`, read by the menu's own scene through the small `servers_file.gd`, `ServersFile`), what each last told of its fights and what its card last showed
  ([server-facts.md](server-facts.md)), the player's name, the keys servers gave before protocol 16; `normalize` — an address typed by hand: with no scheme — `ws://` for
  numbers and `localhost`, otherwise `wss://`, `ws://` with no port — `Protocol.PORT`; `problem` — `ws://`
  from a page over https the browser will not allow), `mirror.watch(net)` at once (events before the world is
  built are piled up by `Mirror._pending`, `replay` after); `start_world` → `_join_world` → `wait_welcome`: waits for the
  welcome (`JOIN_WAIT` 15 s; a refusal — words on the loading screen: «The server does not answer», «The
  game's version is different — refresh the page», «Wrong password», «The server is full»), with other
  bundles — `pending_mods` and a scene restart (decision 153, 5А); with other mod files (the refusal `mods`,
  decision 189) — `_take_mods`: the game's own files for the server's bundles if their hash is the server's,
  else `ModFetch` over this link (the loading screen: «Mod data: 1.2 of 3.4 MB»; over 50 MB the player is told
  the size and joins again to agree), then `server_mods` {url, digest, table} and a scene restart: `use_mods`
  serves the table (`Content.serve`) before `Mods.activate` while the game is on that server, and the game's
  own files again afterwards; a server made in this game is told its own hash; `ModReload.watch_server` takes
  the server's reloads in the world (`mods` → `ModFetch` → `Content.serve` → `reload()`; over 50 MB the
  game leaves the server telling the size, as on joining, and joining again agrees); then `RemoteGen` by
  the seed and the
  server's settings, the map and materials as usual, `actions` — its own `WorldActions` over the world's
  read-only copy (the cursor preview, what a bush gives; the signals are given it by `Mirror`), the body at
  `welcome.at`; `host`, `session`, `storms` — null (the «Testing» page and saving do not touch them),
  `world_maker` — the generator-copy; in the frame `socket.poll()` first thing, `_world_made()` — the
  restoring of sent chunks within the streamer's budget instead of `runner.take_spent()`; `_exit_tree` —
  `socket.leave()`. The «Server» line shows the address.
- `src/client/main.gd` — the copies `clock`, `placed`, `wildlife` in `_ready`; the server's clock and things
  (`Clock.new()`, `Placed.new()`) in `start_world` only for the session (saving and the weather from outside
  of the server inside the game write to them), `host` (with the server node), `net`, `mirror` there too, the
  first `host.flush(net)` at the end of `start_world` (the copies are full before the menu); saving follows
  the server's objects (`save.track(host.player…)`, `session.clock.to_dict()`, `session.placed.to_list()`);
  in the frame: the server node did the tick before Main → `clock.advance` → the sky … `host.flush(net)` (the
  tick's events) → `player.step` → `character.update` → `mirror.tick_input()` (the next frame's tick will take
  it); the «Server» line in «Test data» (`settings_menu.gd`) shows the connection's counters.
