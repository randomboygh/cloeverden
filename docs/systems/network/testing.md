# Server for checking and tests

Part of [Protocol and server](../network.md). A server for checking on GitHub and the tests.

**A server for checking.** `.github/workflows/playtest.yml` runs a server on GitHub behind a tunnel (by default
the test world, 3 bots, 2 hours, `[rules] free_items`) with `--playtest --minutes N --bots N --bot-logs
<folder>` (`Config.playtest`). Its term is `src/server/playtest_host.gd` (`PlaytestHost`, a child node of the
server's scene): stops the server when the minutes run out (5 min before, tells everyone), `/test hour`
extends it (no more than 300 min from the start). **The «/test» commands exist on any server**
(`src/server/test_commands.gd`, `TestCommands`, a child node of the scene, `Server.test_command`): on a server
for checking — from any player, on any other — from the host (`Server.COMMANDS` «test» — `ROLE_PLAYER`, the
role is checked by `Server.command` and `TestCommands` itself; `stop` outside a server for checking — only for
the owner). `bot+`/`bot-` — bots (no more than 5): processes of this same game with `--headless -- --join
ws://localhost:<port> --bot` (and the server's `--password`; from the project's folder `--path` too), on Linux
under `nice` with the log `bot<N>.log`, only on a computer; `Config.bots` start with the start of any server;
when it stops they are killed. `worlds` — the saved worlds (`WorldStore.list_worlds`, by the folder's name),
`world <folder>` — go over to one of them (only a name under `WorldStore.root`, not a path), `new [seed]` — a
new world, `new test` — the test one, `new demo` — the demo one; `mod on`, `mod off`, `mod next` — the test mod (below). The move is `server_main.renew(seed, folder)`: `Server.stop` saves the
world (if the server saves), disconnects everyone with the code `Protocol.CLOSE_RENEW` (4010), the new world
opens on the same port (the tunnel and link are the same), with its own saving (`_open_saves`), and who is a
host, who is blocked and the list of its own pass over from the server (`access`); `renewed` — and
`TestCommands` starts the bots again. The game, on getting 4010, enters again itself (`ServerLink.rejoin_until`: up
to 60 s, every 2 s, «The server is moving to another world…»); a server made in this game — with the bundles of
its new world (`ServerLink.world_mods` takes `hosted.mods`). In the welcome the server says `playtest` and `host` (is the
one who entered a host). In the game «Testing» → the tab «Server» (there with «Show all settings» on, `MainOptions`) is divided into two sections
(`SettingsMenu._server_rows`): «Test server (GitHub)» — start and connect, and on it itself — extend by an
hour and stop; «This server» (on a server) — add and remove a bot, the test or a new world on the server, for a
server made here — a move into this device's worlds, for someone else's — their list into the chat, stop the
server; for a player with no role on an ordinary server — only a line that the host manages this; and under
the strip «Cheats» who may cheat here (below). In single player on a computer — «Make the world a server and call a bot»
(`Settings.host_with_bot`: the world is saved and started as a server, as in «Create a server», with `bots` =
1), in the browser — a line that one's own server and bots are in the PC version (`Settings.test_server` sends
«/test …», the reply is in the chat). **The test mod** (`src/server/test_mod.gd`, `TestMod`, decision 189) is how
the sending of mods' files is checked from a phone, where a server's mods are the build's own: «/test mod on»
makes the server write a few files of its own (`user://test_mod`: a new item `core:test_mod` with its icon and
name, five animals painted another colour and named with a number, the jump's two sounds; about 60 files, 190 KB)
and play with them put over its mods' (`Server.mods_over`), so that no build has its files and every game that
joins takes them; everyone in the world is given the item. «/test mod next» writes the next step (another colour,
pitch and number: a reload the games in the world take), «/test mod off» takes the files away (and the item from
the bags). Only a server that is its own process (not one made in a game: that one reads what the game reads); a
build without raw pictures (a phone's) paints no animals. On the page it is the section «Test mod»: the switch
«With the test mod» (`Settings.test_mod`: the mod's icon `ModFiles.TEST_MARK` is among the server's files the
game plays with) and «Change the mod and reload».

**Who may cheat on a server** is one setting of the server (the user's ask of 2026-12-22), `Config.cheats`
(`Config.CHEATS`): `off` — nobody, as a server comes; `host` — its owner and hosts; `listed` — they and the
players the owner chose (`access.cheaters`, kept with the world by the hash of their key); `all` — everyone.
`Server.may_cheat(key)` decides, asked anew for every message (`Requests.may_cheat`, and `may_debug` with it: AI
debugging); a server for checking is `all` unless `--cheats` says otherwise. It is set before the start and while
the server runs: the section «Cheats» of the «Settings» of its window (`HostScreen._build_cheats`; with «chosen
players» a switch for each player here and for the ones chosen who are away, `ServerLink.cheat_players`), the
same rows on «Testing» → «Server» for its owner (`SettingsMenu._cheats_rows`), `server.cfg`, `--cheats` and the
owner's command `cheats off|host|listed|all|add <who>|remove <name>`, which writes the file too (`Config.keep`).
Each player's game is told by the event `cheats_may` whether it may, the setting and the clock's own pace, after
the welcome and whenever that changes (`Server._tell_cheats`, with a line in the chat when it is let or no more).
There is no switch of the game's own: where the server lets the player cheat, «Testing» simply works
(`Settings.may_cheat`), and opens without the developer mode (`Settings.testing_here`: the flask button and the
pause menu's row, `Hud.show_testing`) with the tabs `SettingsMenu.CHEAT_TABS` («World», «Player», «Markers») and no
«Save». Taken away, it puts the player's own switches back (`Cheats.put_back`); the world's stay for the others who
may and go once nobody may (`Cheats.put_world_back`: the rules, pace, air, wind, moon and weather as the server has
them, no rare phenomenon held; «Defaults» on a server asks for the same by `world_back`). Several who may cheat do not undo each other: a game
sends only what differs from what the server has (`Settings.send_cheats`, `_cheats_known`), and the switches that are
everyone's (`Settings.SHARED`) are taken from the server's rules and clock as they come (`take_shared`), so the page
shows them as they are; so does «Settings» of the server's window, whose change of one setting leaves the others as
«Testing» has them (`ServerMain.apply_settings`). Tests: `security_test` `_test_cheats_setting`, `_test_cheats_told`, `_test_cheats_kept`,
`server_test` `_run_game_cheats`. Shots `host-cheats-*`, `cheats-*` (shot key `on_server`).

The page's switches take effect one way only: they go to the
world's server as `Protocol.CHEATS` (`Settings.send_cheats` on every `apply` and once the season, weather, moon,
hour), in a world of this device too (its `LocalHost` sets `Requests.may_cheat`, and `LocalHost.set_world` gives
the game's own day speed and real weather as a server's `Config`); one table `Settings.CHEAT_SWITCHES` names each
switch's field and key on the wire, and «off» sends `cheats_of(_test_defaults)`, every key as the game comes
(`security_test` `_test_cheats_off`). `src/server/cheats.gd` takes them from one who may cheat: speed
and pace of work, jumps in the air (`Player.cheat_air`), walking through everything (`Body.noclip`, «Noclip» on
«Player»; the benchmark's walks turn it on), skills' growth, overload, endless resources («Endless resources»,
`Inventory.endless`: what is eaten, drunk, built, crafted, burnt, shot or worn down stays in the bag; `remove`,
`use_slot`, `wear_tool` and `set_water` take nothing, moving and throwing away take as ever), hunger, thirst, tiredness,
cold — one's own (`Cheats.OWN`); building, wear, making, free items, animals' attacks, the clock — the whole
world's; once, `at` puts the body at a point (`Player.teleport`): the «Go» of the «Markers» tab
(`Character.go_to_column`, again when it lands) and «To the place of death»; once, `slow_death` («Gentle death» on
«Player», `Settings.slow_death`); once, the benchmark's (`src/client/ui/bench/benchmark.gd`) `weather_now` (the weather as strong
as it gets at once, `Clock.settle_weather`) and `weather_state` (the weather's strengths and what it left on the ground
put back, `Clock.set_state`: the fields of `Clock.STATE_MOST`, each a number clamped, the rest left) and `wildfire`
(a bool: true sets the forest fire round the one asking and holds it as it burns, `Wildfire.light_round`, `hold`;
false puts every fire out with nothing burnt, `Wildfire.put_out`); a season picked begins by `Clock.set_season` (a spring has the leaves back, the
change is told); free building turned on gives the one asking a block of each kind their bag lacks: `Vitals.slow_death` leaves health 1 and food,
water, warmth, energy and stamina at their least, dead in a few seconds, and every window closes
(`Hud.close_windows`). In the developer mode on a server
that does not let the player cheat the tabs «World», «Player» and «Markers» show their switches and «Go» faded with a
line saying why (`Settings.may_cheat`, `SettingsMenu._cheats_note`), where it does a line says which are everyone's; «Give tools», «Give all cards» and «Clear territory» are requests of their own
with the same right (`Protocol.KIT` → `Cheats.give_kit`, `Protocol.ALBUM_KIT` → `Cheats.give_cards`, `Protocol.CLEAR_LAND` → `Territory.clear_painted`,
answered with how many squares went; off a server for checking they go to its log as `cheats`), so they work in a world of this device and
wherever the switches are taken (audit NET-11). The link is the status `playtest-link` of the launch's commit. Where no process of the game can be started (a server made on a phone, `TestCommands.can_start_bots`), a bot is played by
the server itself: `Server.add_bot` makes an account with no connection (`Account.bot`: it never lingers and goes, it
is not saved, its events are dropped), `src/server/server_bot.gd` (`ServerBot`, stepped by `TestCommands._process`)
walks its body by `Body.step` and makes its requests through its `Requests` (paced) with the tasks and lines of the
game's bot (both extend `src/shared/game/player/bot_brain.gd`: the pace, `TASKS`, `LINES`, the task's state, `best_weapon`), given what it works with; «/test bot-» takes it out (`Server.remove_bot`). Elsewhere the bots are games with `--join … --bot`
(`src/client/input/pilot/bot.gd`, `Main.bot`): instead of keys `Bot.move` gives the walking direction and once in a
few seconds takes a task (`TASKS`): walks near the spawn point, writes in the chat, a gesture, drops a thing,
puts a sign with an inscription and a campfire, chops a tree nearby, hunts an animal with `health` nearby (the
animals answer by their own rules); takes things `CRAFT_FREE` by recipe, a dead one revives itself; enters with
a key pair made for the run (each time as a new player: the bots of one machine would otherwise share the device's and
knock each other out) and goes with `Engine.max_fps = Bot.FPS`, so as not to take the processor from the server. How the
server keeps up meanwhile is in its log every 5 minutes, and at once by the command `load` ([server.md](server.md), «the load»).
«Testing» → «Server» → «Start the test server» opens the workflow's page, «Join the test server» finds the address
through GitHub's open API (`src/client/net/playtest.gd`: a running launch → the status of its commit) and
enters under the name from `ServerList`.

**Tests.** `tests/unit/content/mod_files_test.gd` (the mods' files: the list of a set and its hash, the server's side
and the game's over a wire inside the test, the game playing with the files taken, the cache). `tests/server_test.gd`
(`_mods`: the refusal `mods`, the list and files over a socket, `enter` again on the same link, a reload told to
the players; `_reload_reaches`: a game in the world takes a reload; `_run_load_page`: the load counted while a game is in and
the page of the window that shows it; `_run_link_mark`: the mark of the connection, its card, the ping beside a player and in «Copy all»; `_typed`: a server in a process of its own does the commands typed into it at once;
`_game_takes_mods`: the game joins a server
with other files, takes them, restarts its scene and plays with them; and the server's scene in the test's process, bots through `socket.gd`: the entry
and the welcome with the world, the entry events — `you`, `clock`, `props`, `teleport`, each animal once;
refusals — version, password, a full server, a word before `hello`; the body from `input`, digging and the
queue's pause through a socket with events before the reply, the animals' and clock's snapshots go, the chunks
around the body come as the world's records; a broken link — the character waits, a return by the device's key as the
same one with the same bag; `_restart`, `_copied` — the same character at another port, in a copy of the world's folder
and by a key a server gave before protocol 16, the request numbers anew; then the game itself (`scenes/main.tscn` with
`join_url`) enters the server: the world from the sent chunks, the body where the server put it, the copies of
things, animals and the clock are full, another player's digging and one's own change the copy's cells, what
was dug lies on the ground as a list; `bye` and a short wait; `who`, `say`, `kick` with code 4001, `stop` — the
port is closed, nobody enters; one's own server from the menu `LocalHost.host` and the host's commands give /
tp / ban / unban / whitelist with refusals by key and name; the С7 tunnel with a fake cloudflared — a script
that prints an address: the address, the link in the log, the process killed on `stop`; `url_in`,
`--tunnel`). `tests/unit/net/seal_test.gd`, `own_player_test.gd`, `security_test.gd` `_test_identity` and `_test_own_character` —
[identity.md](identity.md). `tests/unit/net/net_test.gd` (messages there and back), `net_requests_test.gd` (through the loop: entry with `clock` and
`props`, `input`, digging, crafting and a tick with the events `you`/`shop`/`made` before the reply, `vitals`
only on a change, a chest by a cell and its `chest`, a thing by a cell into the copy and out of it, a campfire
put out, an animal born / running / pushed / left in the copy (`snap` only when it moved), a drop and `drops`,
death and `revive` with `teleport`, `say` once; a clock snapshot of another shape is refused; a request that
does not fit; a repeat and a stale number; leaving — and nothing more about the world), `far_world_test.gd` (a player over a
socket far from a base: nothing they are told names what it holds; near it all of it is told once, walked off the lights,
blueprint and beasts go, back again it is as it is by then; the feed goes through `Mirror` into the client's own copies;
a big store in parts; the team's things; a rejoin; the loop tells all), `sight_test.gd` (who is seen in the dark, by the
moon, clouds, snow, fires, lamps, torches and what stands between; what the events say of a shape and how its made-up number
comes back in a request; group work, music, boats, the roster), and in `server_test` `_run_dark` the same in the game itself
at night: a bot out of the light is no figure, comes near as one without a name, is named nearer; `_test_layers` in
`content_test.gd` (`net/` loads only `content/`, `src/server/` does not load `src/client/`, the client loads
`src/server/` only from `local_host.gd`); `save_test` (death through the server, a dead world, the server node
under the root and goes away with the scene), `progress_test`, `frame_test` play through the loop.
