# NET audit (deep audit 2026-12-03, commit 5e87467)

**What I read.** In full: `src/server/player_link.gd` (927), `server_base.gd`, `server_handshake.gd`, `server.gd`,
`server_accounts.gd`, `server_store.gd`, `requests.gd` + all five `requests_*.gd` parts, `player.gd`,
`src/client/net/local_host.gd`, `connection.gd`, `socket.gd`, `mirror.gd` (event handling), `remote_placed.gd`.
In part: `server_main.gd` (renew, _swap_world, _process), `server_access.gd` (roles, refusal), `server_commands.gd`
(`_tp`, `add_bot`), `server_mods.gd` (`_mods_asked`), `content_host.gd` (`pieces`), `test_commands.gd` (command),
`server_link.gd` (welcome, close, rejoin), `remote_gen.gd` (forget, hold_drops), `ice.gd` (thin ice, holes),
`storms.gd` / `felling.gd` / `actions_gather.blow_down` (storm fall and wash-up events), `actions_boat.step_boats`,
`placed_fires.gd` (emitters), `placed.tap_top`, `wildlife.gd` update (`moved`), `territory.used/paint`,
`inventory.spoil/stamp`. Docs: `docs/systems/network/pitfalls.md`, grep of `network/*.md`, `NETWORK_SECURITY.md`.
Tests: `security_test.gd` test list, `_test_every_request_junk`, `_test_kit_and_land`; `server_test.gd` setup, rejoin.
Old audit: `docs/audit/full-audit-2026-11-27/areas/NET.md` (NET-1..20), each re-checked in code.

**Checks run** (scratch scripts in `scratchpad/work-NET/`, headless Godot 4.5.1, desktop, `XDG_DATA_HOME` own):
- `bench_net.gd`: server on seed 5, bots over real sockets on the spawn; base of 1,500 `tools:big_chest` (8 things
  each) + 3,000 `tools:fence`; then 2,000 more chests and every chest filled; join with a known key.
- `bench_rejoin.gd`: same base; one key reconnecting with a raw WebSocket each frame for 5 s.
- `bench_rate.gd`: one client sending INPUT at 240 Hz and 360 Hz with a request every 0.1 s, 15 s each.
- `bench_pack.gd`: chunks streamed in 20 s and the cost of `_packed` (one chunk record + zstd).
Logs: `bench3.log`, `rejoin2.log`, `rate.log`, `pack.log` in the same folder. All numbers are one run each except
where a median is given (median of 5 for encode/save/chest; median over 120–200 frames for flush/frame times).

**Request kinds added since 4abe839**: VESSEL_JUMP (no args, `jump_off` checks riding/dead, server picks the spot),
TOP_TAP (reach via `_near`, `is_tabletop`, slot from the cell, `build` right, in PACED), KIT and CLEAR_LAND (both
`may_cheat`, logged for hosts). All four are in the junk test; KIT/CLEAR_LAND have `_test_kit_and_land`, TOP_TAP
`_test_requests_table`, VESSEL_JUMP a case in security_test. PING handled before rules. No hole found in them.

**Limits.** No phone measurements; web-only behaviour (browser inbound buffer) not run. Visible effect of NET-108
not observed in a client. The 16-bot runs had only 10 online (NEW_PLAYERS 10/min refused the rest; that itself
is NET-104).

---

### NET-101 · High · Robustness
- **What:** On every join and rejoin the server sends every placed thing in the world, with every chest's contents,
  in one PROPS frame, built and encoded for that player in one frame. Its size grows with the world. Once it passes
  `BUFFER` (4 MB) no player can join: `_put` refuses the frame, closes with 4005 (slow), the game treats 4005 as
  "lost" and joins again for 30 s, the same frame is refused each time. Also the client's inbound buffer is 4 MB.
- **Where:** `src/server/player_link.gd:401-404` (`if _all: … out.append(_event(Protocol.PROPS, [session.placed.to_list()]))`);
  `src/server/server_base.gd:52` (`const BUFFER := 4 << 20`); `src/server/server_accounts.gd:119`
  (`if peer.ws.get_current_outbound_buffered_amount() + bytes.size() <= peer.room:`); `src/client/net/socket.gd:20`
  (`const BUFFER := 4 << 20`); `src/client/net/server_link.gd:387-388` (`lost` includes `CLOSE_SLOW`).
- **Evidence:** bench_net: 1,500 chests (8 things) + 3,000 fences → PROPS 861–1,107 KB, `to_list`+encode median
  48–92 ms desktop. 3,500 big chests filled → PROPS 6,328 KB; a join with a known key: welcome never arrives, socket
  closed 4005, security log `"slow: the connection could not take a frame of 6480272 bytes (0 waiting): closed"`.
  The same PROPS is built over the loop in single player on every load (`_all` starts true; `RemotePlaced.take_all`).
- **Why it matters:** a long-lived server with big bases becomes unjoinable for everyone, with no error but a
  reconnect loop; before that, each join costs the server 50–90 ms (desktop) and single player on a phone ≈0.5–1 s
  at load (×10).
- **Proposed fix:** send things by chunk with the world copy (PROPS of a chunk after its CHUNK, PROP_GONE-all on
  FORGET), as CELLS/DROPS are; or at least split PROPS into frames ≤ `STREAM_ROOM` taken from the stream room; send
  chest contents only when a chest is opened (they are already sent as CHEST on change). A test joining a world whose
  things pass 4 MB.
- **Effort:** M · **Risk:** medium (client RemotePlaced must handle per-chunk add/forget; blockers) · **Confidence:** high

### NET-102 · High · Security
- **What:** A player with a key (any player on a server without a password) can reconnect as fast as they like; each
  hello with a known key runs `rejoin()`, whose next flush rebuilds the whole join (PROPS, PLANS, VESSELS, every
  ANIMAL, all chunks of the zone). Known keys skip every hello limit.
- **Where:** `src/server/server_handshake.gd:84-94` (existing account: `a.link.rejoin()`), `:179`
  (`known` bypasses `PASSWORD_TRIES` and `NEW_PLAYERS`); `src/server/player_link.gd:244` (`_all = true`), `:401-407`.
- **Evidence:** bench_rejoin (base as NET-101): server frames with nobody rejoining median 16.7 ms; with one key
  reconnecting each frame through raw sockets (88 hellos in 5 s, replies not decoded) median **54.6 ms, max 96.5 ms**
  (≈18 FPS for every player).
- **Why it matters:** one client degrades the server for everyone, cost grows with the world (Critical by the
  severity rule if confirmed on a real dedicated server; High here because it needs a big base to bite hard).
- **Proposed fix:** at most one hello per key per ~2 s (refuse WHY_WAIT, flag "rejoin"); cache the encoded PROPS
  frame per placed-change generation (one encode shared by all joiners); NET-101's per-chunk props removes most of it.
- **Effort:** S (rate limit) + M (cache) · **Risk:** low · **Confidence:** high (cost measured; DoS end to end in-process)

### NET-103 · High · Correctness
- **What:** The client sends INPUT every frame while the body moves, with no cap; the default frame cap is none
  (`fps_limit` 0, vsync = display rate). The server reads at most `MSG_RATE` 300 messages a second and silently drops
  the rest, requests included. A dropped request is never answered: its `Reply` stays pending, the action never happens.
- **Where:** `src/client/main.gd:288` (`mirror.send_input()` each frame); `src/client/net/mirror.gd` `send_input`
  (sends when anything changed: position changes every frame); `src/client/settings_base.gd:57`
  (`FPS_LIMITS := [0, 30, 60]`), `:119` (`"fps_limit": 0`); `src/server/server_base.gd:73-74`;
  `src/server/server_accounts.gd:37-55` (`_within_rate` drops any kind).
- **Evidence:** bench_rate: INPUT at 240 Hz + a request every 0.1 s for 15 s → 150/150 answered; at **360 Hz →
  85/150 answered**, 65 never; security log filled with `flood: messages more often than 300 a second are not read`.
- **Why it matters:** on 360 Hz monitors (and 240 Hz plus PICKUP each step and other requests) taps, crafts and
  placements are silently ignored, and a host's security log flags normal players.
- **Proposed fix:** client sends INPUT at most every 1/60 s (and on a request, as now); server counts INPUT apart
  from requests (drop surplus INPUT only, never a request; or answer a dropped request `null`). A socket test at
  400 INPUT/s that every request is answered.
- **Effort:** S · **Risk:** low · **Confidence:** high

### NET-104 · Medium · Security
- **What:** Behind the tunnel every connection is `127.0.0.1`, and three join limits still key on the address or are
  global, so one person can shut every newcomer out (still open in part: NET-2): (a) 8 wrong passwords a minute
  from "the" address make every new player wait (`_wrong[address]`, no `_local` exemption); (b) `FETCHING_MAX` 32
  slots for taking mods: a client that says hello with other mods' digest and asks `MOD_LIST` every < 30 s holds a
  slot for `FETCH_WAIT` 900 s (per-address 4 is skipped for local), so 32 of them block everyone who must download
  mods; (c) `NEW_PLAYERS` 10 a minute is global: 10 hellos with empty keys a minute keep all genuinely new players
  out (and fill `max_players`).
- **Where:** `src/server/server_handshake.gd:181-187` (password window by address), `:203-209` (global new
  players), `:70` (`not _local(peer.address) and _fetching(peer.address) >= FETCHING_PER_ADDRESS`);
  `src/server/server.gd:85-86` (fetch timeouts); `src/server/server_mods.gd:110` (`peer.fetched_at = _now()` on any ask).
- **Evidence:** traced; (c) seen in the benches (16 bots → 10 online, the rest WHY_WAIT).
- **Why it matters:** a public tunnel server (the normal way friends join) can be locked for newcomers cheaply.
- **Proposed fix:** for local addresses count wrong passwords per name and raise the bar; free a fetch slot when no
  piece was asked for N s *and* nothing is left queued, cap a fetch's life at its size/rate; make NEW_PLAYERS per
  address off-tunnel and log + `/security` show it on the tunnel. Tests in `security_test.gd` for (a)–(c).
- **Effort:** S–M · **Risk:** low · **Confidence:** high (a, b traced), high (c measured)

### NET-105 · Medium · Correctness
- **What:** When the server moves to another world (`/test world|new`), every player comes back with a key the new
  world does not know, so the server gives each a new random key and a new character. The client keeps one key per
  URL, so: op'd hosts and authors lose their role (their new key is in no list), moving back to the first world gives
  everyone a new character there (their old one is orphaned), and with more than 10 players the 11th onwards get
  WHY_WAIT (NEW_PLAYERS) for the whole 60 s rejoin window.
- **Where:** `src/server/server_handshake.gd:98-103` (`record.is_empty()` → `a.key = Crypto…generate_random_bytes`),
  `:203-209`; `src/client/net/server_link.gd:294` (`ServerList.remember(join_url, key, …)`), `:349-357`
  (CLOSE_RENEW, `REJOIN_WAIT` 60); `src/server/server_main.gd:279-285` (access merged, keys of accounts not).
- **Evidence:** traced (not run).
- **Proposed fix:** on a hello after a move, adopt the presented key when it is well-formed and not banned (the old
  world's file name is its hash, so moving back finds the character), or keep keys per world on the client; skip
  NEW_PLAYERS for keys the previous world knew (carry them with the access lists). A `server_test` case: op, move,
  op still a host; move back, same character.
- **Effort:** S · **Risk:** low · **Confidence:** medium

### NET-106 · Medium · Performance
- **What:** Many world events go to every player wherever they are, encoded once per link: PROP/PROP_* and CHEST
  (a chest's whole contents on each change), VESSEL (each 0.1 unit a rowed boat moves), PLAN_CELLS, GHOST_THING,
  ANIMAL, ICE_HOLES (whole list), and DROPS. DROPS is not filtered by the chunks the client holds, unlike CELLS,
  GRASS and CRACKS, and the client stores the list for a chunk it never had (`world.drops[key] = list`).
- **Where:** `src/server/player_link.gd:422-424` (`for key in _drops: … DROPS [key, session.world.drops.get(key, [])]`,
  no `_sent.has`), `:750-751`, `:815-816`, `:827-880`, `:893-896`; `src/shared/game/vessels.gd:18`
  (`TELL_MOVE := 0.1`); `src/client/net/mirror.gd:176` (`game.world.drops[args[0]] = args[1]`).
- **Evidence:** one chest change with 10 links: median 100 µs desktop (bench_net); in the bench, filling 3,500 chests
  slot by slot sent a CHEST per change to every link and closed two idle bots as "slow" (4 MB queued).
- **Why it matters:** bandwidth and server CPU grow with world activity × players, not with what is near; phones on
  mobile data take everything; storms (wash-up, fruit, drift) change drops near every player.
- **Proposed fix:** filter DROPS, CHEST, PROP_* and VESSEL by `_sent` (the chunk of the thing; a vessel by the zone);
  encode an event once and share the bytes among links (a per-tick event cache in Session/Server).
- **Effort:** M · **Risk:** low (with NET-101 props become per chunk) · **Confidence:** high (traced), cost medium

### NET-107 · Medium · Performance
- **What:** Each player's per-frame flush (60 Hz) does work that grows with the world and the players: the land
  count `Territory.used()` over every claim and `budget()` on every flush and every request; the ring scan of the
  whole zone when nothing is left to send; the `_sent` sweep; PEOPLE loops over all players per player (O(P²)).
- **Where:** `src/server/player_link.gd:371` (`var land := [session.territory.used(who.id), session.territory.budget(who.id)]`),
  `:503-528` (ring scan and `_sent` sweep each flush with room), `:566` (`for p in session.players`);
  `src/shared/game/territory.gd:204-209` (`used`: every claim).
- **Evidence:** bench_net flush (server `flush()` timed in the loop): 1 bot median 170 µs (max 0.3–2.5 ms); 10 bots on
  one spot median 0.94–1.1 ms, max 2.2–6.3 ms (desktop). The hosted server («Создать сервер») runs this inside the
  host's game frame.
- **Proposed fix:** tell LAND on `claims_changed`/`squares_changed`/team change only; keep a "zone complete" flag per
  link reset on a new home chunk, FORGET or `_again`, and skip the scan while set; PEOPLE from a per-chunk index.
- **Effort:** S–M · **Risk:** low · **Confidence:** medium (measured as a whole, not split by part)

### NET-108 · Medium · Correctness
- **What:** Animal snapshots over a socket miss most steps of the animals no player is looking at. `_snap` looks only
  at `wildlife.moved`, which holds the animals that stepped in the *last tick*; snapshots go every 0.1 s, and such
  animals step on their own 0.1 s beats in other ticks. Those in the chunks a client holds but off every screen are
  told rarely, their last step (and `moving` false) often never, until they come near.
- **Where:** `src/server/player_link.gd:655` (`var those: Array = wild.animals.duplicate() if _snap_all else wild.moved + _born`);
  `src/shared/game/wildlife.gd:72` (`moved.clear()` each update), `:105`; `src/server/server_base.gd:41`
  (`SNAP_EVERY := 0.1`); `src/shared/game/wildlife_base.gd:74` (`FAR_STEP := 0.1`). Over the loop snap_every is 0, so
  single player is not affected.
- **Evidence:** traced; not observed in a client.
- **Why it matters:** an animal walking in from off-screen slides from a stale place; the map and sounds use stale
  positions; a stopped animal keeps "moving" in the copy.
- **Proposed fix:** a per-link set of animals stepped since the last snapshot (filled from a `stepped`-like signal or
  a step counter on Animal compared to the link's last snapshot tick).
- **Effort:** S · **Risk:** low · **Confidence:** medium

### NET-109 · Low · Docs
- **What:** The flood kick does not work as documented. `refused` decays at `MSG_RATE` a second, so a client is put out
  only when it sends more than 2 × MSG_RATE (600/s) for a while; between 300 and 600/s its messages are dropped
  forever without a kick (see NET-103). The doc says "at FLOOD_KICK 3 s of excess — disconnection".
- **Where:** `src/server/server_accounts.gd:41` (`peer.refused = maxf(0.0, peer.refused - dt * MSG_RATE)`), `:47`;
  `docs/security/NETWORK_SECURITY.md:17`.
- **Proposed fix:** decide which is meant; fix code or doc. **Effort:** S · **Risk:** low · **Confidence:** high

### NET-110 · Low · Architecture
- **What:** Single player still flushes differently from a socket after #1109 (NET-11): `deliver` flushes the whole
  link with no room limit after *every* message, INPUT events included, so each frame runs two full flushes (after
  INPUT and after the tick) and the loop sends SNAP/PEOPLE before a request's reply, which a socket does not
  (`flush(0)` after requests only). A comment in `actions_boat._feel_flow` still says the loop's body is never stepped.
- **Where:** `src/client/net/local_host.gd:158-163` (`var back: Array = Array(link.flush())` for any message);
  `src/server/server_handshake.gd:38-44`; `src/shared/game/actions_boat.gd` comment above `_feel_flow` (lines 464-468, func at 469).
- **Proposed fix:** in `deliver`, flush only when `reply is PackedByteArray`, with `flush(0)`, as `_take` does.
- **Effort:** S · **Risk:** low · **Confidence:** medium (traced; loop cost not measured)

### NET-111 · Low · Robustness
- **What:** A link with no connection keeps marking chunks: `_on_drops`, `_on_laid` and `_on_cracks` are not guarded
  by `send_world` and `drop_events` does not clear them, so a server-played bot (`add_bot`, never flushed) collects
  every chunk whose drops or cracks change, for its whole life; a lingering player its `_cells`/`_again` for 30 s.
- **Where:** `src/server/player_link.gd:746-751`, `:773-775`, `:313-315` (`drop_events` clears outbox and `_born` only).
- **Proposed fix:** clear `_drops`, `_cracks`, `_cells`, `_grass`, `_again`, `_squares` in `drop_events`.
- **Effort:** S · **Risk:** low · **Confidence:** high (bounded by chunk count, so Low)

---

## Old NET rows, checked in code

- NET-1 fixed (`STREAM_ROOM`, `_put` closes 4005, client rejoins) — but see NET-101 for the join frame.
- NET-2 still open in part (behind the tunnel): see NET-104.
- still open: NET-3 rest (autosave). Measured on the NET-101 base with 17 accounts: `saves.save` median 17.5–18.9 ms,
  first one 110–137 ms (desktop). Request flushes are `flush(0)` (fixed part holds).
- NET-4, NET-5, NET-6, NET-7, NET-8, NET-9, NET-12, NET-13, NET-14, NET-16, NET-17, NET-18, NET-20 fixed (verified
  in code: no save per leave, `_holes` in rejoin, `_revive_at` needs `may_cheat`, PEOPLE uses `in_hands()`, `_hashes`
  cache + `refusal` table, server/requests split, PERSON split, `authors` merged and `_save_access()`, DEAD_AFTER +
  PING, `CHUNK_MOST`, `keeps`, `leap`, `_tp` clamp, `BODY_MOST`).
- NET-10 open in part: requests split into parts, but a new kind still touches protocol, a `requests_*` match,
  PACED, mirror and docs by hand (not re-measured).
- NET-11 fixed by #1109 except NET-110.
- NET-15 fixed per #1030 (`put_beside`/`commit`/`discard`; not re-run).
- NET-19 fixed in part: `_test_every_request_junk` covers every kind with junk; many kinds still have no
  socket-level case (e.g. GATHER, PLACE, LAND_PAINT, TEAM_KICK).

## Healthy (leave alone)

- `Requests` chain: every branch type-checks with `_fit`, slots by `_slot`, things by `_near` (reach) and territory
  `may`; the junk test sends 16 junk arg sets to every kind. New kinds (VESSEL_JUMP, TOP_TAP, KIT, CLEAR_LAND) fit.
- Backpressure: `_put` checks buffer room and `put_packet`, closes 4005, the client rejoins; chunks wait on
  `STREAM_ROOM`; dead links closed after `DEAD_AFTER` 20 s; client pings. Pack+zstd of one chunk ~165 µs.
- Move checks (`_take_claim`, CLAIM_GAP_MAX, CATCH_UP credit, leap = jump) and `in_hands()`.
- ServerStore: one snapshot per save, per-thing cached JSON texts, `stamp` bumped on every `changed`.
- Rejoin brings everything (`rejoin()` resets all "send again" state, outbox cleared, history counts resent).
- Thin ice (#1113): server decides breaks, ICE_HOLES (≤256) to all, plunge on vitals; storm fall uses
  `looks_changed` → chunk resent; wash-up/fruit via DROPS (see NET-106 for filtering).

## Not covered

- Web client inbound behaviour (browser WebSocket buffer, 4096 queued packets) under a hidden tab or long hitch.
- Phone numbers (×10 estimates only); a real dedicated server with 20+ players over the internet.
- `content_host.gd` / `mod_fetch.gd` / `mod_cache.gd` beyond `pieces` and `_mods_asked`; `tunnel.gd`; `console.gd`;
  `server_bot.gd`; `cheats.gd` clamps (old audit checked).
- Desync of client predictions over the loop after NET-11 (boats with passengers, ladders, knockback) — needs a
  scenario run with `check_moves` on; frame_test turns pacing off.
- Races between Runner tick order and `poll()/flush()` (one frame of latency at most, not a bug found).
