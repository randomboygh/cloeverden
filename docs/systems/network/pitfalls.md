# Who calls, what stays direct, pitfalls

Part of [Protocol and server](../network.md). Who calls the protocol, what stays direct, the pitfalls.

**Who calls.** `controls.gd` (dig, place, act, plant, eat), `gathering.gd` (gather, pick up), `props.gd` (place
a thing), `inventory_window.gd` (eat, plant, drop, repair, put on and take off (`WEAR`, `TAKE_OFF`), chests,
sorting, the trash can, take a chest), `craft_panel.gd` (crafting, queue, station), `death_screen.gd` (revive).
On the loop the reply comes at once: the functions that returned `bool` (`controls.dig_at`,
`gathering.gather`, `props.put_from_bag`) take it from `Reply.value`; through a socket they return `false`
before the reply, and what is done by the reply (`_did`, the sound of eating, the trash can's toast) goes
through `then`.

**The hands before the answer** (decision 227; `src/client/input/work/hands_ahead.gd`, `work_foresight.gd`; only over a
socket). The works of the hands go through `Controls._ask`: the body swings with the press, and at the strike
(`Controls.STRIKE`) of a work foreseen its sound, the bits that fly, the buzz and the tree's shudder come whether the
answer is in or not (`_show_strike`). What the work changes (the cell, the tree fallen, the things) comes from the server
alone, so nothing is taken back; a work refused before its strike is only a silent swing. The next swing is counted from
the ask (`HandsAhead.rest`), so the ping does not slow the hands while it is shorter than the swing. Foreseen
(`WorkForesight`, by the rules of `WorldActions` over the client's copies, changing nothing): digging, chopping, mowing,
gathering, placing a block, mending, tilling, watering, weeding, reaping, a blow and a swing at the air (whether a blow
landed the server alone knows, so its knock and the flinch come with the answer). Shots, fishing, drinking, animals tended,
the build and the farming mode begin with the answer, paced from the ask all the same. A new work of the hands is asked by
`_ask`; one whose look follows from the copies gets its branch in `WorkForesight`, and `server_test`
(`_run_hands_ahead`) holds what is foreseen against what the server answers. Measured 2026-12-27 through a line with a
delay added, to the start of the swing / to its sound / shovel strokes in 3 s of digging: 100 ms there and back 150 / 240 ms
/ 9 before, 4 / 120 ms / 15 after; 250 ms: 287 / 373 ms / 6 before, 5 / 120 ms / 11 after; in one's own world 14 strokes.

**What stays direct.** Through the loop the world is one object (decision 153, 2А): the chunks made
(`WorldGen.needed`, the stages), the cells' edits (`actions.cell_changed` → chunks, `placed.cell_changed` of
the server's things), the things on the ground (`world.drops`, the event `drops` only names the chunk) and the
wind (`game.storms`) the client reads from the session; through a socket the same comes in the messages
`chunk`, `cells`, `drops` with a list (the copy has no wind yet). Saving and the start (`start_bag`, `find_home`,
the body's first place `LocalHost.place`) go to `game.host.player` / `host.workshop` directly: this works only when
the server is in the same process; the «Testing» page's switches and actions are requests (`CHEATS`, `KIT`,
`CLEAR_LAND`) in both modes. The body's movement is the client's (decision 153, 3А); through a socket (and through
the loop in the developer mode, `LocalHost.check_own_moves`, user 2026-12-10: the second step of the body cost a
phone several ms a frame) the server checks it with its own body (`src/server/player.gd`, `check_moves`); the hands
are paced either way (`Requests.paced`), and with the check on so a body put somewhere by code, not walked, must be put on the server too
(`main.host.place(at)`), or the server keeps it where it was and after `STRIKES` puts the client back; the
picture tools that put it anywhere call `LocalHost.trust_client` (audit NET-11). Tests and tools write to
the server's objects (`main.host.player`, `main.session.clock`, `main.session.placed`,
`main.session.wildlife`), and read the copies through the interface.

**Pitfalls.** A variable under `Reply` is not typed (`var r = game.net.request(…)`: the type of a nested class
is not inferred). A request given to the host past `Connection` (as in a test) shifts the counter: the next
requests of the connection with a lower number are refused. `bytes_to_var` on garbage writes an engine error:
`decode` gives `[]`, but the size check and the header's version will be added by С3. Reference cycles between
RefCounted (player ↔ workshop, body ↔ player, host ↔ connection) are not freed — `run_tests` writes «ObjectDB
instances leaked»: the link back is a signal or an argument (`flush(net)`), not a field; the session's
players list is the one such link left on purpose, broken by `Session.close()` when the session ends. The copy on the client
lags behind the server by a `flush`: a test that writes to `host.player` waits a frame before reading
`game.character`. The chest's signal `Inventory.changed` is connected with the cell (`bind(e.cell)`), not with
the record: the record holds the bag, the bag would hold a `Callable` with the record — a cycle; `is_connected`
and `disconnect` check the same `bind`. Who «looks» at an animal (`near`, every frame against a step of 0.1 s)
is decided by the session (`Wildlife.look_from`): the animals on the player's screen as the client sent it in
`input` (a rectangle turned with the camera, no more than `NEAR` 28 units to each side; until the screen is
sent — a circle `NEAR`). Through a socket: the request numbers are per link, on a new link (the page was
reloaded) they are from one again (`PlayerLink.rejoin`), so a repeat after a break is not weeded out — only
within a link. The server's scene added under the root in a test's `_initialize` is made ready (`_ready`) only
with the next frame: wait for `server.server != null`. `WebSocketPeer` connections in one process (the server
and bots) open in two or three frames; `get_close_code()` is −1 when there is no server or the link broke
with no closing frame. One process listens on one port: `server_test` takes 7791, the game 7777.
