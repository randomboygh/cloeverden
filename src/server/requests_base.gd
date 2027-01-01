extends RefCounted
## A player's requests on the server, part 1 (see requests.gd): the scripts it uses, its limits,
## signals and fields, and the helpers every later part uses: args of the right types, a slot,
## another player, the clock, a bag, a thing within reach.


const Protocol := preload("res://src/shared/net/protocol.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const PlanHistory := preload("res://src/shared/game/plans/plan_history.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const Kites := preload("res://src/shared/game/hands/kites.gd")
const Ropes := preload("res://src/shared/game/placed/ropes.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Cheats := preload("res://src/server/cheats.gd")
const DuelBots := preload("res://src/server/duel_bots.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const PhotoPrint := preload("res://src/shared/game/people/photo_print.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Carries := preload("res://src/shared/game/people/carries.gd")
const Hives := preload("res://src/shared/game/beasts/hives.gd")
const Outfits := preload("res://src/shared/game/player/outfits.gd")
const Whetstone := preload("res://src/shared/game/craft/whetstone.gd")
const PotCook := preload("res://src/shared/game/placed/pot_cook.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const HomeChores := preload("res://src/shared/game/people/home_chores.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")

## The longest text a sign is sent to be written (Placed.sign_text cuts it to the sign's).
const SIGN_MAX := 600
## The longest name an animal is sent to be given (Bonds.clean_name cuts it to its own).
const NAME_LONG := 64
## The longest picture a canvas is sent to be painted with (Picture.MOST_TEXT).
const PAINT_MAX := Picture.MOST_TEXT
## The most fields a look asked for at a mirror may have (Looks.FIELDS has 12).
const LOOKS_MOST := 16
## The longest title and text a book is sent to be written with (Books cuts them to its).
const BOOK_TITLE_MAX := Books.TITLE_MOST * 4
const BOOK_BODY_MAX := Books.BODY_MOST * 2
## The longest note a request may carry (a note item holds at most 600 letters, content_schema `note_letters`).
const NOTE_MAX := 1200
## A cover's dye named in BOOK_WRITE: an item id, so long at most.
const BOOK_DYE_MAX := 64
## Letters a line of chat keeps at most, and a host's command (it begins with «/», and `motd` carries a
## message of its own, Motd.MOST); lines in a while at most.
const CHAT_MAX := 160
const COMMAND_MAX := 400
const CHAT_LINES := 5
const CHAT_WINDOW := 8.0

## How near another player must be to invite one who takes invitations only from those near
## (Teams.near_only), in world units (as far as the chat is heard, Server.CHAT_RANGE).
const TEAM_REACH := 30.0
## How near (world units) to where they fell a dead one asking to come back there must ask.
const REVIVE_NEAR := 1.0
## The requests whose work takes the hands' time (see `paced`), and the seconds of it a
## player may be ahead of the clock (a quick finger along a stroke, a reply late).
const PACED := [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.GATHER, Protocol.PLANT,
	Protocol.PLANT_AT, Protocol.PROP_PUT, Protocol.PROP_PUT_AT, Protocol.PROP_MOVE, Protocol.LIGHT_PUT, Protocol.BUILD,
	Protocol.FARM_WORK, Protocol.VESSEL_LAUNCH, Protocol.VESSEL_BOARD, Protocol.SIGN_WRITE, Protocol.SIGN_TURN, Protocol.PAINT, Protocol.CARVE, Protocol.HEDGE_TRIM, Protocol.PROP_DRINK, Protocol.MEND, Protocol.TOP_TAP, Protocol.PIN_TAP, Protocol.IVY_CUT, Protocol.MIRROR_LOOKS,
	Protocol.PROP_PLUCK, Protocol.PHOTO_PRINT, Protocol.BOOK_WRITE, Protocol.BOOK_SHELVE, Protocol.BOOK_TAKE,
	Protocol.BOOK_GUEST, Protocol.BOOK_SIGN, Protocol.BOOK_COPY, Protocol.BOOK_COPY_SHELF, Protocol.NOTE_WRITE, Protocol.ROPE_THROW,
	Protocol.ZIP_TAKE, Protocol.BURY, Protocol.SKETCH, Protocol.MAP_WRITE, Protocol.NOTE_PIN, Protocol.NOTE_UNPIN]
const WORK_AHEAD := 2.0
## The requests of the build mode that change the blueprint: each one done is a step of the
## player's undo (`history`, PlanHistory).
const RECORDED := [Protocol.PLAN, Protocol.PLAN_TURN, Protocol.PLAN_CLEAR, Protocol.PLAN_THING,
	Protocol.PLAN_THING_MOVE, Protocol.PLAN_THING_TAKE, Protocol.PLAN_COPY,
	Protocol.PLAN_BLUEPRINT]
## The requests a dead player may make (2026-12-03 audit GAME-101): coming back, the
## fight's end, talk, teams, land and the switches; anything else (digging, picking up
## their own sack, striking) is refused while `who.is_dead()`.
const WHILE_DEAD := [Protocol.REVIVE, Protocol.PREPARE, Protocol.FIGHT_BRAVE, Protocol.CHAT, Protocol.TEAM_INVITE,
	Protocol.TEAM_ACCEPT, Protocol.TEAM_DECLINE, Protocol.TEAM_LEAVE, Protocol.TEAM_KICK, Protocol.TEAM_NAME,
	Protocol.TEAM_CHAT, Protocol.TEAM_NEAR_ONLY, Protocol.MARKS_SHARE, Protocol.LAND_PAINT, Protocol.LAND_RIGHTS, Protocol.LAND_COLOR, Protocol.AI_DEBUG,
	Protocol.CHEATS, Protocol.MOD_PUT, Protocol.SORT, Protocol.CRAFT_PAUSE, Protocol.TIME, Protocol.RESOW, Protocol.THANKS_READ]
## The requests that take no hands' time but are told to every player or change what they
## see (a team's name, land rights and colour: the claims list to everyone; a gesture; a thanks, told to its builder; a bell rung, heard far; a call
## «Сюда» and the markers shown to the team;
## a melody saved, started, joined or stopped, Music; a bottle opened, whose map lays the land out, Treasure; one thrown into the sea, SeaPost; a sky lantern let go, SkyLanterns; an outfit put on whole, looked for in the chests; a line of the team's list of needs): at
## most SPARING_TIMES of them in SPARING_WINDOW seconds, the rest refused (audit NET-3: one
## client toggling a land colour made the server send every player the claims each frame).
const SPARING := [Protocol.TEAM_INVITE, Protocol.TEAM_NEAR_ONLY, Protocol.TEAM_NAME, Protocol.LAND_RIGHTS, Protocol.LAND_COLOR, Protocol.GESTURE, Protocol.PROP_RING,
	Protocol.MELODY_SAVE, Protocol.MELODY_DELETE, Protocol.PLAY_MELODY, Protocol.PLAY_JOIN, Protocol.PLAY_STOP,
	Protocol.CREW_JOIN, Protocol.KITE, Protocol.OPEN, Protocol.SEA_CAST, Protocol.SKY_LANTERN, Protocol.PRESENCE, Protocol.CALL_HERE, Protocol.MARKS_SHARE,
	Protocol.TRADE_ASK, Protocol.DRAW, Protocol.DUEL_ASK, Protocol.DUEL_BOT, Protocol.CARRY_ASK,
	Protocol.NAME_ANIMAL, Protocol.THANK, Protocol.THANKS_READ, Protocol.NAME_PLACE, Protocol.UNNAME_PLACE,
	Protocol.BOARD_BEGIN, Protocol.BOARD_JOIN, Protocol.BOARD_MOVE, Protocol.BOARD_SAY,
	Protocol.CARD_BEGIN, Protocol.CARD_JOIN, Protocol.CARD_ACT, Protocol.CARD_HAND, Protocol.CARD_BOT,
	Protocol.MUSIC_BOX_WIND, Protocol.MUSIC_BOX_PUT, Protocol.MUSIC_BOX_JOIN,
	Protocol.OUTFIT_WEAR, Protocol.OUTFIT_SAVE, Protocol.HOME_CHORES,
	Protocol.ERRAND_ASK, Protocol.ERRAND_SAY, Protocol.ERRAND_TICK, Protocol.ERRAND_DROP]
## What takes the hands besides PACED, refused to one who carries another player or is carried (Carries), and
## to one in the saddle (Riding), to one with a shield up (Guards) and to one on a zip line (Zips).
const HANDS := [Protocol.DRAW, Protocol.CREW_JOIN, Protocol.SEA_CAST, Protocol.SKY_LANTERN]
## What one carried or carrying does only once they are parted, which it does first: sitting, lying down, falling asleep,
## boarding; one in the saddle gets off first, one on a zip line lets go.
const PARTS := [Protocol.SIT_ON, Protocol.LIE_IN, Protocol.SLEEP, Protocol.VESSEL_BOARD, Protocol.VESSEL_LAUNCH]
const SPARING_TIMES := 6
const SPARING_WINDOW := 2.0
## The seconds a paced request that tells no swing costs (one set down, one sown).
const WORK_STEP := 0.25
## Seconds between two mods put on the server by one player (Protocol.MOD_PUT): each is
## unpacked, read and sent to every player, so it is not done faster.
const MOD_PUT_EVERY := 5.0

## The player said `text` in the chat (trimmed and cut; "/…" a command).
signal chatted(text: String)
## The player said `text` to their team.
signal team_chatted(text: String)
## Something the player asked looked wrong (`what`: "pace", "malformed"), for the server's log.
signal flagged(what: String, detail: String)

var session
## The character playing (Character) and their workshop (Workshop).
var who
var workshop
## The last request answered and its reply, for a request sent twice.
var last_seq := -1
var last_reply: Array = []
## When the last lines of chat were said (seconds).
var _chat_times: Array[float] = []
## When the last requests of SPARING were done (seconds).
var _sparing_times: Array[float] = []
## The bags and chests lying in the player's bag a request opened, by slot (see _bag).
var _opened := {}
## Whether the hands' work is paced (over a socket and over the loop alike, Server and
## LocalHost; off in unit tests), the seconds of it owed
## and when they were last counted.
var paced := false
## Whether the player's playtest switches and actions are taken (Protocol.CHEATS, KIT,
## CLEAR_LAND): in a single game always (LocalHost), on a server by its one setting
## (Server.may_cheat, looked at with each message).
var may_cheat := false
## Whether the player may see what the animals have in mind (Protocol.AI_DEBUG): as
## may_cheat; and whether they asked to (PlayerLink sends Protocol.MINDS).
var may_debug := false
var ai_debug := false
## Whether the switches taken go to the server's log (`flagged`): on a server that is not a
## playtest one, where they change the world for everyone.
var log_cheats := false
## The clock's own pace on this server (Config.day_speed): the playtest's «Ход времени»
## multiplies it; and its own rules (Config.rules), which «По умолчанию» gives back.
var day_speed := 1.0
var own_rules := {}
## Whether the player may put their own mod on the server (Protocol.MOD_PUT): the owner's
## and the authors' (Server.may_author, with each message; never in a single game); and what takes the whole zip
## (Server.put_mod: (mod, bytes) -> {"files", "skipped", "error"}).
var may_author := false
var author := Callable()
## Whether the player may take names of the land off (Protocol.UNNAME_PLACE): the server's hosts (Server.is_host, with each
## message), and in a single game its player (LocalHost).
var may_host := false
## The mod being put (Protocol.MOD_PUT): its id, the pieces it has in all, the bytes so
## far and how many came; when the last was taken (seconds).
var _put_mod := ""
var _put_pieces := 0
var _put_bytes := PackedByteArray()
var _put_got := 0
var _put_at := -INF
## The player's undo and redo of the blueprint (PlanHistory), while they are in the world.
var history
var _owed := 0.0
var _owed_at := -1.0
## The player's ping as their game measured it last (Protocol.TIME), seconds; -1 not yet. Shown to the host, no rule goes by it.
var ping := -1.0


func _init(s, w, shop) -> void:
	session = s
	who = w
	workshop = shop
	history = PlanHistory.new(s.plans)



## True when `args` are of `types`, one each.
static func _fit(args: Array, types: Array) -> bool:
	if args.size() != types.size():
		return false
	for i in types.size():
		if typeof(args[i]) != types[i]:
			return false
	return true


## True when `v` is a face of a block: a step along one axis, or none (the block looked at from within). The
## cells across it are worked out of it (Tools.area_cells, brush_cells), and any other has fewer than two ways across.
static func _is_face(v: Vector3i) -> bool:
	return absi(v.x) + absi(v.y) + absi(v.z) <= 1


static func _slot(inv, i: int) -> bool:
	return i >= 0 and i < inv.slots.size()


## Who a number stands for in what the client was told (PlayerLink.player_told); without it (a test) every player goes by
## their own.
var told := Callable()


## The player the client knows under `number`, alive, other than this one; null for none.
func _told(number: int):
	var p = told.call(number) if told.is_valid() else _player(number)
	return p if p != null and p != who and not p.is_dead() else null


## Player `id` for what is asked face to face (`kind`: a trade, a duel), null for one the client does not know by name:
## one near in the dark gets the word `closer`, as one far off does, so nobody is found there by asking.
func _faced(id: int, kind: String, closer: String):
	var p = _told(id)
	if p != null and p.id == id:
		return p
	if _player(id) != null:
		who.nag(kind, closer)
	return null


## The player numbered `id` in the world, alive, other than this one; null for none.
func _player(id: int):
	for p in session.players:
		if p != who and p.get("id") == id and not p.is_dead():
			return p
	return null


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## The bag `where` names: the player's for null, a chest's for the cell of the thing
## that holds it, a bag or chest lying in the player's bag for its slot (opened, see
## Inventory.open; its things go back after the request), a raft's or boat's cargo for its id
## as a String (ActionsBoat.cargo), a tame animal's saddlebags for "a" and its id (Riding.bags), the
## quiver worn for "quiver"; null for a cell with no such
## thing within reach, or a slot without one.
func _bag(where: Variant):
	if where == null:
		return who.inventory
	if where is String and where == "quiver":
		return who.inventory.quiver
	if where is int:
		if not _opened.has(where):
			var bag = who.inventory.open(where)
			if bag == null:
				return null
			_opened[where] = bag
		return _opened[where]
	if where is Vector3i:
		var e: Dictionary = _near(where)
		if e.is_empty() or not session.placed.may_open(who, e):
			return null
		# A hand in a beehive: its bees may sting (Hives).
		if Hives.is_hive(e):
			session.hives.disturb(who, e)
		return session.placed.set_again(who, e).get("items")
	# A raft's or boat's cargo, by its id (Protocol.BAG_PUT).
	if where is String and where.is_valid_int():
		return session.actions.cargo(who, where.to_int())
	if where is String and where.begins_with("a") and where.length() < 20 and where.substr(1).is_valid_int():
		return session.riding.bags(who, where.substr(1).to_int())
	return null


## The station that works by itself (StationLoads.takes) a bag named `where` (_bag) is of, {} for any other bag.
func _station(where: Variant) -> Dictionary:
	var e: Dictionary = session.placed.by_key(where) if where is Vector3i else {}
	return e if StationLoads.takes(e) else {}


## Whether the bag named `where` (_bag) is of a station lying in the player's bag: nothing is laid into it till it is set
## down, and the player is told so.
func _packed_station(where: Variant) -> bool:
	if _packed(where) == "":
		return false
	who.nag("packed", Lang.line("[set_it_down_first]", [Items.title(_packed(where))]))
	return true


## The item id of the station lying in the player's bag whose slots `where` (_bag) names; "" for any other bag.
func _packed(where: Variant) -> String:
	var s = who.inventory.slots[where] if where is int and _slot(who.inventory, where) else null
	return s[0] if s != null and Items.alone(s[0]) > 0.0 else ""


## Whether the bag named `where` (_bag) is of a station that works by itself, set down or lying in the player's bag.
func _of_station(where: Variant) -> bool:
	return not _station(where).is_empty() or _packed(where) != ""


## `who` took something out of thing `e` set down, or took it away: a stranger's (by who set it down, else by the
## claim it stands in) ends their protection after a death (Fights.took_from). One open to all is nobody's.
func _took(e: Dictionary) -> void:
	if e.is_empty() or Items.get_item(e.item).get("open_to_all", false):
		return
	var by: int = e.get("by", 0)
	session.fights.took_from(who, by if by != 0 else int(session.territory.claim_at(e.cell).get("by", 0)))


## The thing named `key` (Placed.key_at) when it is within the hand's reach (one that stores things within WorldActions.STORE_REACH), else {}; with
## `item`, only one of that item.
func _near(key: Vector3i, item := "") -> Dictionary:
	var e: Dictionary = session.placed.by_key(key, item)
	if e.is_empty() or not WorldActions.within_hand(who, session.placed.center(e), e.get("items") != null):
		return {}
	return e
