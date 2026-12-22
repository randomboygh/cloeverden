# Servers found in the home network

Status: ACTIVE (queue 2ж item 6, decision 218). No Russian copy yet (the weekly thread makes it).

**What the player sees.** «Присоединиться» → «Сервер» has a section «В этой сети» between the password and the
recent servers: a row per server heard in the same network (name · players/most, the address under it, a lock
when it asks a password, faded with «другая версия» when its build differs). A tap puts the address in the field
(and the caret in the password when one is asked). While none is heard a muted line says they are looked for.
Not in the browser: a web page has no UDP, the section is not built there.

**How.** Plain UDP beside the WebSocket, two fixed ports (`src/shared/net/lan.gd`):

| Who | Binds | Sends |
|---|---|---|
| server (`src/server/lan_beacon.gd`, opened by `ServerMain.open_beacon` once it listens) | `Lan.ASK_PORT` 7778 | its card to whoever asked; every `Lan.ANNOUNCE` (3 s) the card as a broadcast to `Lan.HEAR_PORT` |
| game (`src/client/net/lan_finder.gd`, owned by `join_screen.gd` while it is open) | `Lan.HEAR_PORT` 7779 (any free port when taken) | `Lan.ASK` («CLOEVERDEN?») as a broadcast to `Lan.ASK_PORT` every `Lan.ASK_EVERY` (2 s) |

Both directions run, so a server is found when one side's Wi-Fi drops incoming broadcasts. Broadcasts go to
255.255.255.255 and to each private address's /24 broadcast (`Lan.broadcasts`: a computer of several networks
sends the first out of one of them only). Two ports, so a server and a game on one computer each bind theirs;
a second server on one computer only broadcasts. A server unheard for `Lan.FORGET_AFTER` (8 s) leaves the list.

The card is JSON: what the server tells of itself ([server-facts.md](server-facts.md): the name, the players, the
password, the build, where players may fight) and `port` (the WebSocket's). The game makes the address
`ws://<sender ip>:<port>` itself (`Lan.card_of`).

**Android.** `permissions/change_wifi_multicast_state` is on in `export_presets.cfg`: Godot's Android socket
takes Wi-Fi's multicast lock while broadcasting is enabled on it (`PacketPeerUDP.set_broadcast_enabled`), without
which many phones drop incoming broadcasts.

**Settings.** On by default; `server.cfg` `[server] lan=false` or `--no-lan` turns it off; a server bound to
`127.*`/`localhost` never announces. Single player has no socket and no beacon.

**Security** (`docs/security/NETWORK_SECURITY.md`). The server answers only the question's exact bytes, only
from a private address (`Lan.is_private`: 10/8, 172.16/12, 192.168/16, 169.254/16, loopback, fc00::/7, fe80::),
once per `LanBeacon.REPLY_GAP` an address and `REPLIES_MOST` a second in all, and reads at most `READ_MOST` a
frame: no amplifier for the internet. The game lists only a card ≤ `Lan.PACKET_MOST` bytes from a private IPv4,
of this game, every number typed and in bounds, the name through `Protocol.clean_text` (`ServerFacts.TITLE_MOST`
letters).
The card tells nothing a player at the door would not see (no password, no keys).

**Tests.** `net_test` `_test_lan` (a question answered on loopback test ports, the card's fields, forgetting,
the broadcast heard); `security_test` `_test_lan` (strangers, rate limits, junk cards, the name made safe).
Shot `ui-main-menu-join-lan` (made-up servers).
