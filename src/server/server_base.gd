extends RefCounted
## The server over the network, part 1 (see server.gd): the scripts it uses, its limits, a
## connection (Peer) and a player's account (Account), its fields, and the small helpers
## every later part uses.


const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const ServerStore := preload("res://src/server/server_store.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Config := preload("res://src/server/config.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Content := preload("res://src/shared/content/content.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const ContentHost := preload("res://src/server/content_host.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const OwnMods := preload("res://src/shared/content/own_mods.gd")

## Seconds a character stays in the world after its connection is lost or a goodbye,
## out of their land (see linger_of).
const LINGER := 30.0
## How far a line of chat is heard, in world units (sixty cells: about a screen and a half).
const CHAT_RANGE := 30.0
## Seconds a connection has to say who it is (HELLO, ENTER), and to finish the WebSocket handshake before it.
const HELLO_WAIT := 10.0
const HANDSHAKE_WAIT := 3.0
## Seconds one told its mods' files are not the server's (Protocol.WHY_MODS) has to take
## the server's and ask to be let in again, seconds it may ask for nothing meanwhile, and such
## connections at most (they are not counted with those that have not said hello: a
## tunnel's all come from one address).
const FETCH_WAIT := 900.0
const FETCH_IDLE := 30.0
## A connection takes the mods' files for at most FETCH_LIFE seconds and the time their
## size takes at FETCH_SLOWEST bytes a second (never past FETCH_WAIT); only a piece asked
## for or sent keeps it from FETCH_IDLE, not a list asked again nor an ENTER said again:
## behind a tunnel one person cannot hold the FETCHING_MAX places for long
## (2026-12-03 audit NET-104).
const FETCH_LIFE := 60.0
const FETCH_SLOWEST := 16 << 10
const FETCHING_MAX := 32
## Such connections from one address at most, so one player cannot keep the others
## waiting (this machine's, a tunnel's, count only towards FETCHING_MAX).
const FETCHING_PER_ADDRESS := 4
## Seconds between the animals' snapshots over a socket (PlayerLink.snap_every).
const SNAP_EVERY := 0.1
## Seconds between the other players' snapshots to a player (PlayerLink.people_every).
const PEOPLE_EVERY := 0.05
## Seconds between the teammates' columns on the map (Protocol.MATES).
const MATES_EVERY := 0.5
## Seconds a new player must stay before the world keeps their record when they have
## made nothing their own (keeps: a script joining with fresh keys fills no disk,
## 2026-11-27 audit NET-17).
const NEWCOMER_KEPT := 120.0
## Bytes a frame may hold going out (the chunks of С3.2 are large), and coming in (a
## client sends only small messages: a bigger one is not taken).
const BUFFER := 4 << 20
const INBOUND := 256 << 10
## Frames a connection may have queued going out: a join tells every animal one by one,
## so far more than a frame's worth (a frame refused is a connection too slow, _put).
const QUEUED_MAX := 1 << 15
## Bytes waiting to go out to a player above which the world is not streamed to them
## (new chunks, the animals' and the people's snapshots wait): a phone on mobile data
## takes the chunks at the pace its link carries, and what changed is not stuck behind
## them (2026-11-27 audit NET-1).
const STREAM_ROOM := 256 << 10
## Seconds a close asked for may take before the socket is dropped without one (a peer
## that reads nothing never answers it).
const CLOSE_GRACE := 3.0
## Connections that have not said hello yet, at most, and from one address at most. All
## of a tunnel's come from this machine, so its own address has no limit of its own (a few
## silent sockets would shut every newcomer out: 2026-11-27 audit NET-2); once PENDING_MAX
## wait, the oldest of them is put out to make room for the new one.
const PENDING_MAX := 16
const PENDING_PER_ADDRESS := 4
## Messages a connection may send a second, and in a burst: more are not read, and one
## that keeps sending past it (FLOOD_KICK seconds' worth of MSG_RATE refused) is put out.
## The count of refused ones fades FLOOD_FADE of MSG_RATE a second, so any steady excess
## over about a quarter more than MSG_RATE is put out in time (it faded at the whole
## MSG_RATE: only past twice the rate, the rest refused forever; audit NET-109).
const MSG_RATE := 300.0
const MSG_BURST := 600.0
const FLOOD_KICK := 3.0
const FLOOD_FADE := 0.25
## Where the body is (Protocol.INPUT) is counted apart, INPUT_RATE a second, INPUT_BURST in
## a burst: one more is let go unread (a newer one follows), never a request's room, and
## counts INPUT_REFUSED of a message refused towards FLOOD_KICK (a client on a 360 Hz
## screen loses no request; 2026-12-03 audit NET-103).
const INPUT_RATE := 120.0
const INPUT_BURST := 240.0
const INPUT_REFUSED := 0.25
## The server's own time the messages of one connection may take: WORK_SHARE of it, WORK_BURST
## seconds at once. A request past that is not refused, it waits for its turn (_take_in_turn),
## all of them in their order: one who undoes a whole blueprint over and over (up to 60 ms each,
## five times that on a phone) slows their own requests, not everyone's game. Where the body is
## (INPUT) never waits: told late, an honest walk looks like a leap. WORK_MOST is the most ever
## counted, so nobody waits over 2 s for the next one; once more than WAITING_MOST of them, or
## WAITING_BYTES, wait, it is a flood; WAITING_NOTED go into the security log.
const WORK_SHARE := 0.25
const WORK_BURST := 0.25
const WORK_MOST := 0.75
const WAITING_MOST := 600
const WAITING_BYTES := 1 << 20
const WAITING_NOTED := 60
## Wrong passwords from one address in PASSWORD_WINDOW seconds before a new player from
## it waits that long (one the server knows comes in all the same); new players in
## NEW_WINDOW seconds at most.
const PASSWORD_TRIES := 8
const PASSWORD_WINDOW := 60.0
## Behind a tunnel everyone comes from this machine: wrong passwords there count by the
## name tried (PASSWORD_TRIES), and all of them together up to PASSWORD_TRIES_LOCAL; new
## players up to NEW_PLAYERS_LOCAL, not NEW_PLAYERS: one person cannot shut the door on
## every newcomer with a few tries (2026-12-03 audit NET-104).
const PASSWORD_TRIES_LOCAL := 40
const NEW_PLAYERS_LOCAL := 30
## How often the records of wrong passwords and of flags are rid of the old (_prune), seconds.
const PRUNE_EVERY := 60.0
const NEW_PLAYERS := 10
const NEW_WINDOW := 60.0
## Questions of what the server is (Protocol.ABOUT) answered to one address in ABOUT_WINDOW seconds, and to all of
## a tunnel's players together (they come from this machine): «Присоединиться» asks each server once when it opens.
const ABOUT_ASKS := 12
const ABOUT_ASKS_LOCAL := 60
const ABOUT_WINDOW := 10.0
## Times one player is let in: REJOIN_BURST in a row, then one each REJOIN_GAP seconds.
## Each brings the whole join again (the things, the zone's chunks), so one coming in
## every frame would slow the server for everyone (2026-12-03 audit NET-102); a
## few quick ones (a page reloaded, a link lost twice) pass.
const REJOIN_GAP := 2.0
const REJOIN_BURST := 4.0
## Names only the server goes by (lower case): a player may not take them.
const RESERVED_NAMES := ["сервер", "server", "admin", "админ", "система", "system"]
## How the keys of the server's own bots begin (add_bot); a player's begins with KEPT, so none
## can come as a bot.
const BOT_KEY := "bot:"
## What begins a player's key (Account.key), and the old ones in the lists of `access` (kept).
const KEPT := Seal.KEPT
## Why one was not let in (Protocol.WHY_*), as the hosts are told it (_note).
const WHY_NOTES := {Protocol.WHY_VERSION: "[another_version_of_the_game]", Protocol.WHY_PASSWORD: "[wrong_password]",
	Protocol.WHY_FULL: "[server_is_full]", Protocol.WHY_NAME: "[a_name_is_required]",
	Protocol.WHY_BANNED: "[on_the_ban_list]", Protocol.WHY_LIST: "[not_on_the_list_of]",
	Protocol.WHY_TAKEN: "[the_name_is_taken]", Protocol.WHY_CHANGED: "[by_a_code_given_up]"}
## What may give a command (command): a host (`op`), an owner (the player who made the
## server in the game) and the terminal or the host's window, each able to do all the
## one before can; and the commands each needs (COMMANDS, the one place they are named).
enum { ROLE_PLAYER, ROLE_HOST, ROLE_OWNER, ROLE_CONSOLE }
const COMMANDS := {"who": ROLE_HOST, "say": ROLE_HOST, "motd": ROLE_HOST, "kick": ROLE_HOST, "give": ROLE_HOST,
	"tp": ROLE_HOST, "ban": ROLE_HOST, "unban": ROLE_HOST, "bans": ROLE_HOST, "whitelist": ROLE_HOST,
	"hosts": ROLE_HOST, "help": ROLE_HOST, "?": ROLE_HOST, "security": ROLE_HOST, "reload": ROLE_HOST,
	"kills": ROLE_HOST, "stats": ROLE_HOST, "load": ROLE_HOST,
	"op": ROLE_OWNER, "deop": ROLE_OWNER, "stop": ROLE_OWNER, "owner": ROLE_OWNER,
	# Who may put their own mods on the server from the editor (may_author).
	"author": ROLE_OWNER, "unauthor": ROLE_OWNER, "authors": ROLE_HOST,
	# Who may use the switches of «Тестирование» (may_cheat).
	"cheats": ROLE_OWNER,
	# The copies of the world (WorldBackups).
	"backup": ROLE_OWNER, "backups": ROLE_OWNER, "restore": ROLE_OWNER,
	# Any player on a playtest server (Config.playtest), a host elsewhere (TestCommands).
	"test": ROLE_PLAYER}
## Who may give «test» and its words off a playtest server (any player may on one):
## a host, the owner for those that change the server under everyone (refusal).
const TEST_ROLES := {"world": ROLE_OWNER, "new": ROLE_OWNER, "mod": ROLE_OWNER, "stop": ROLE_OWNER}
## The lists of `access` that go by a player's key (key → name); `listed_keys` is name → key.
const BY_KEY := ["banned_keys", "hosts", "owners", "authors", "cheaters"]
## Codes given up that are remembered (`access.retired`), the last ones: whoever still holds one is told so.
const RETIRED := 1000
## Lines the security log keeps (security), and seconds between two lines of one kind
## about one player (the others are counted into the next).
const SECURITY_KEPT := 500
const SECURITY_EVERY := 10.0
## Seconds between two notes of each player's refusals and work in the journal of fights (Server._note_fighters).
const NOTED_EVERY := 5.0
## Letters a name may have.
const NAME_MAX := 24
## The codes a connection is closed with: 1000 the client's own goodbye, 1001 the
## server stopping, 4000 refused at hello (or no hello), 4001 kicked by the host, 4002
## the same player came in again elsewhere.
const CLOSE_STOP := 1001
const CLOSE_REFUSED := 4000
const CLOSE_KICKED := 4001
const CLOSE_ELSEWHERE := 4002
## 4003: put out for sending far more than a client does; 4004 heard nothing from for
## Protocol.DEAD_AFTER seconds; 4005 too slow to take what is sent (Protocol's codes).
const CLOSE_FLOOD := 4003
const CLOSE_SILENT := Protocol.CLOSE_SILENT
const CLOSE_SLOW := Protocol.CLOSE_SLOW
const CLOSE_SEAL := Protocol.CLOSE_SEAL

## Polls a close waits after the last message sent, so the message goes first: a close
## frame goes before the data queued (wslay sends control frames first).
const CLOSE_AFTER := 2
## The longest kind of a message told in the log (slowest): what a player sends may be any text.
const KIND_MOST := 24


## A connection: a socket, and the player on it once welcomed.
class Peer extends RefCounted:
	var ws: WebSocketPeer
	var since: float
	var address := ""
	## Its seal, null before the hello; the device the hello says it is (Seal.name_of its key, true once a
	## sealed message came) and the name said there; who the player is (Account.key), once ENTER showed that
	## they hold the code of their character.
	var seal: Seal
	var device := ""
	var name := "?"
	var key := ""
	## What the server knew the player by before was looked through (_come_over).
	var looked := false
	var account: Account
	## A close asked for (see close_after), in this many polls.
	var close_code := 0
	var close_reason := ""
	var close_in := 0
	## Messages it may still send now (MSG_RATE), when that was counted, and how many
	## past it were not read lately.
	var tokens := MSG_BURST
	var tokens_at := -1.0
	var refused := 0.0
	## INPUT messages it may still send now (INPUT_RATE).
	var inputs := INPUT_BURST
	## Seconds of the server's work its messages took lately (WORK_SHARE), when that was
	## counted, and those waiting for their turn ([bytes, Player.grip]), with their bytes in all.
	var worked := 0.0
	var worked_at := -1.0
	var waiting: Array[Array] = []
	var waiting_bytes := 0
	## Its ENTER was right but for the mods' files (Protocol.WHY_MODS): it may ask for them
	## before it says ENTER again.
	var fetching := false
	## When it last asked for some, or was sent some.
	var fetched_at := 0.0
	## The mods' files it asked for (ContentHost.Feed), null until it asks.
	var feed: ContentHost.Feed
	## When it last sent anything (Protocol.DEAD_AFTER), and when its close was asked
	## (CLOSE_GRACE; -1 none).
	var heard_at := 0.0
	var closing_at := -1.0
	## Bytes it may have waiting to go out (BUFFER; a test makes it small).
	var room := BUFFER

	## Closes the socket after what was sent went out.
	func close_after(code: int, reason: String) -> void:
		if close_code == 0:
			close_code = code
			close_reason = reason
			close_in = CLOSE_AFTER

	## Closes the socket now: what waits to go out does not go first (a close frame goes
	## before it), nothing more is sent.
	func close_now(code: int, reason: String) -> void:
		if close_code == 0:
			close_code = code
			close_reason = reason
			close_in = 0
			ws.close(code, reason)


## A player known to the server: their key, their character (the link) and the
## connection they are on, if any. The key is no secret: KEPT and the hash of the public half of
## their character's code (CharacterCode.name_of), the same on every server; a bot's is BOT_KEY and its number.
class Account extends RefCounted:
	var id := 0
	var name := ""
	var key := ""
	var link: PlayerLink
	var peer: Peer
	## When the connection was lost, and how long the character waits.
	var left_at := -1.0
	var linger := LINGER
	## A bot played by the server itself (ServerBot, add_bot): no connection, never left
	## to linger and go.
	var bot := false
	## When a player new to the world came (-1: one the world knew before): see keeps.
	var came_at := -1.0
	## Times it may still be let in now (REJOIN_BURST), when that was counted.
	var rejoins := REJOIN_BURST
	var rejoins_at := -INF
	## What its game was last told of the cheats (Protocol.CHEATS_MAY); [] nothing yet.
	var cheats_told: Array = []
	## Seconds of the server's work its requests took since they were last noted, and its steps refused as noted then
	## (Server._note_fighters).
	var work := 0.0
	var refused := 0
	## Bytes sent to it, and seconds of the server's time that what it asked and what it was sent took, in all (ServerLoad).
	var sent := 0
	var spent := 0.0

	## The times it may be let in at `now` (REJOIN_GAP).
	func rejoins_now(now: float) -> float:
		return minf(REJOIN_BURST, rejoins + (now - rejoins_at) / REJOIN_GAP)


var session
var config: Config
## The save (ServerStore), null for a world not saved: it goes by a number of this run then (map_name).
var store
var _run_id := WorldStore.id_of({})
## What the welcome tells of the world: seed, settings, mods, materials, spawn.
var world_info := {}
## The mods' files the world plays with, for the games that lack them (decision 189).
var content: ContentHost
var tcp := TCPServer.new()
var peers: Array[Peer] = []
## The accounts by key.
var accounts := {}
## When the players' refusals and work were last noted (_note_fighters).
var _noted_at := -1.0
var next_id := 1
var listening := false
## The animals were let into the world (with the first player: they come around people).
var wild := false
## Stop was asked: the connections are being closed (done tells when they are).
var stopping := false
## Lines for the terminal (the server's scene prints them).
var lines: Array[String] = []
## Who may come in, kept in the world's save (ServerStore.ACCESS): the keys blocked
## (with the name each had), the names blocked (lower case), whether only the names on
## the list are let in, the list (lower case), and the keys of the hosts (who may give
## commands in the chat) with the name each had.
## The owner (`owners`, key → name) may also op and deop and stop the server (COMMANDS) and hand
## the role over (`owner`; `owner_named` from then on: whoever makes the server in the game
## again does not get it back, make_host).
## The names on the list come in with the key they first came with (`listed_keys`, name →
## key), so nobody else gets in by typing a name on it. The keys are Account.key: whoever
## reads the world's folder learns nothing to come in as somebody with.
## The authors (keys → names, `author` of the owner) may put their own mods on the server
## from the content editor (may_author), with no command of a host. The cheaters (keys →
## names, `cheats add` of the owner) may cheat while Config.cheats is "listed" (may_cheat).
## The retired are the codes given up for others (ServerStore.player_name of their keys).
var access := {"banned_keys": {}, "banned_names": [], "listed_only": false, "listed": [], "hosts": {},
	"owners": {}, "owner_named": false, "listed_keys": {}, "authors": {}, "cheaters": {}, "retired": []}
## What looked wrong, newest last ({"at", "id", "name", "what", "detail", "level"}), and
## when each kind about each player was last written (SECURITY_EVERY) with how many since.
var security_log: Array = []
## Does «/test <rest>» for one of a role (TestCommands.command), its answer.
var test_command: Callable
## How the server keeps up, in words for the command `load` (ServerLoad.words, the server's scene; none in tests).
var load_words: Callable
## The copies of the world, null where it is not saved, and what puts it back to one, given its name: why it cannot, "" when it
## does (ServerMain.restore).
var backups: WorldBackups
var go_back: Callable
## Bytes that went out to everyone and came in from them (ServerLoad).
var sent := 0
var got := 0
## The message of the last poll that took longest: its kind and microseconds (ServerLoad names it in a long tick).
var slowest := ["", 0]
## Keeps a setting a command changed in the settings file: (key) -> bool (Config.keep, the
## server's scene; none in tests).
var keep_setting: Callable
## Who might cheat at the last flush (Config.cheats).
var _cheats_was := ""
var _flag_at := {}
## Wrong passwords by address (this machine's as "local", and by "local|name" too):
## the times of the last ones; the times new players came, the same way (_where).
var _wrong := {}
## When _flag_at and _wrong were last rid of what is past their windows (_prune).
var _pruned_at := -INF
var _new_at := {}
## The times ABOUT was answered, by address (_where).
var _asked := {}
## The keys of those who were here when the server went over from another world
## (ServerMain.renew): they come back as known, past NEW_PLAYERS (2026-12-03 audit NET-105).
var moved_keys := {}
## The rules of play the players were last told (flush).
var _rules_sent := {}
## The message of the day they were last told (flush).
var _motd_sent := ""
## Seconds of silence a player's connection is taken for dead after, and the bytes
## waiting above which the world is not streamed (Protocol.DEAD_AFTER, STREAM_ROOM; a
## test makes them small).
var dead_after := Protocol.DEAD_AFTER
var stream_room := STREAM_ROOM
## Seconds a newcomer's record waits (NEWCOMER_KEPT; a test makes it 0).
var newcomer_kept := NEWCOMER_KEPT


func _init(s, cfg: Config, info: Dictionary) -> void:
	session = s
	config = cfg
	world_info = info
	content = ContentHost.new(Content.ROOT, info.get("mods", []))
	_motd_sent = cfg.motd

## What the game on `device` (Peer.device) keeps its player's map of this world under (WorldStore.map_name).
func map_name(device: String) -> String:
	return WorldStore.map_name(store.world_id() if store != null else _run_id, device)

## The players in the world: their accounts, by id.
func players() -> Array:
	var out: Array = accounts.values()
	out.sort_custom(func(a: Account, b: Account) -> bool: return a.id < b.id)
	return out

## Players connected now.
func online() -> int:
	var n := 0
	for key in accounts:
		if accounts[key].peer != null:
			n += 1
	return n

## What the server tells of itself to a game that has not joined it (ServerFacts): in the home network and in answer
## to Protocol.ABOUT.
func facts() -> Dictionary:
	var minutes: int = session.rules.newcomer_minutes if session != null else 0
	return ServerFacts.of(config.title, online(), config.max_players, config.password != "",
		session.rules.pvp if session != null else config.pvp, minutes)

## The item meant by `what`: its id, the part after the colon, or its name.
static func _item(what: String) -> String:
	var id := Items.canon(what)
	if Items.has(id):
		return id
	for i: String in Items.IDS:
		if i.get_slice(":", 1) == what or Lang.t(Items.title(i)).to_lower() == what.to_lower().replace("_", " "):
			return i
	return ""

## Every connection is closed (after stop, over a few polls).
func done() -> bool:
	for peer in peers:
		if peer.ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
			return false
	return true

## Whether two words are the same, compared in a time that does not tell how much of
## them matched.
static func _same(a: String, b: String) -> bool:
	var x := a.sha256_buffer()
	var y := b.sha256_buffer()
	var d := 0
	for i in x.size():
		d |= x[i] ^ y[i]
	return d == 0

## Connections that have not said hello (from `address`; "" any).
func _pending(address := "") -> int:
	var n := 0
	for p in peers:
		if p.account == null and p.close_code == 0 and not p.fetching and (address == "" or p.address == address):
			n += 1
	return n

## The connection that has waited longest without a hello (one is, see _pending).
func _oldest_pending() -> Peer:
	var oldest: Peer = null
	for p in peers:
		if p.account == null and p.close_code == 0 and not p.fetching and (oldest == null or p.since < oldest.since):
			oldest = p
	return oldest

## The connections taking the mods' files before a hello (Peer.fetching), from `address`
## ("" any).
func _fetching(address := "") -> int:
	var n := 0
	for p in peers:
		if p.account == null and p.close_code == 0 and p.fetching and (address == "" or p.address == address):
			n += 1
	return n

## What the door's counts go by for `address` (_wrong, _new_at): all of this machine's
## together.
static func _where(address: String) -> String:
	return "local" if _local(address) else address

## How long a connection may take the mods' files (FETCH_LIFE).
func _fetch_life() -> float:
	return minf(FETCH_WAIT, FETCH_LIFE + float(content.size if content != null else 0) / FETCH_SLOWEST)

## Whether `address` is this machine's (a tunnel's connections all come from it).
static func _local(address: String) -> bool:
	return address in ["127.0.0.1", "::1", "::ffff:127.0.0.1", "localhost"]

## The player here called `what`: by their number (as «who» lists it), else by their name: a number is
## never another who took it for a name.
func _find(what: String) -> Account:
	var named: Account = null
	for key in accounts:
		var a: Account = accounts[key]
		if str(a.id) == what:
			return a
		if a.name == what:
			named = a
	return named

func _say(text: String) -> void:
	lines.append(text)

static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

