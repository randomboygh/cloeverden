extends "res://tests/unit/test_case.gd"
## A hacked client: thousands of requests of a player who is a stranger to the neighbour, with arguments that mean
## something (MEANT) and with nonsense (docs/security/SECURITY_TESTING.md). security_test has a check for each hole
## found, this looks for the next one: the kinds of requests and the types of their arguments are read from the
## server's own code (_signatures), so a request added later is tried by itself. After each request:
## - no rule broke off half way (a script error);
## - nothing of the neighbour's and their teammate's changed (_theirs), but what is open to all by design (OPEN), and in
##   a world with a server's start (_try's `start`, Peace) nothing of its camp and of the land kept round it;
## - there are no more things in the world (_census), but for the requests that make some (MAKES), and no fewer, but for
##   those that spend some (SPENDS): what only moves things loses none of them;
## - the requests of the playtest and of the server's owner (FORBIDDEN) did nothing.
## And a stranger to them all who stands far off (`away`), so holds none of the land here, is told of no place here
## (docs/security/NETWORK_SECURITY.md, «What the client sees»); and one who stands near, in every other yard on a night
## with no moon (`dark`), is told of nobody they do not see (Sight), but in what says so on purpose (NAMING).
## The seeds are fixed, so a run is the same each time. By hand, a longer run, other seeds or a few kinds:
##   FUZZ=20000 FUZZ_SEED=7 FUZZ_ONLY=dig,prop_put godot --headless --path . --script res://tests/run_tests.gd -- request_fuzz
## which also prints how often each kind did something: one that never does wants its line in MEANT. With FUZZ_OPEN=1 the
## neighbour's land is open to all, and what fails are the kinds of requests the test would catch with a right not asked;
## with FUZZ_START=1 the yards are those with the start of a server's world.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Outfits := preload("res://src/shared/game/player/outfits.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Sight := preload("res://src/shared/game/player/sight.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const ScriptErrors := preload("res://tests/script_errors.gd")

## Requests a run, those in one yard, and those between two looks at what the others do (_life).
const REQUESTS := 3000
## And those in yards with the start of a server's world on nobody's land.
const START_REQUESTS := 900
const YARD_EVERY := 250
const LIFE_EVERY := 25
## The world: SIZE by SIZE cells, HIGH levels, ground up to GROUND, feet on FEET. From BORDER east it is the neighbour's
## land, west of HOME the thief's own, nobody's between them.
const SIZE := 32
const HIGH := 16
const GROUND := 3
const FEET := 4
const BORDER := 16
const HOME := 8
## The columns of two walls four blocks high, for ropes, doors and windows: one on nobody's land, one the neighbour's right
## on the border.
const CLIFFS := [11, BORDER]
## Where the station the thief needs stands: on nobody's land, the neighbour's things within its reach.
const STATION := Vector3i(13, FEET, 20)
## The cell newcomers come in at in a yard with the start, and where the thief stands there (_life).
const START := Vector3i(12, FEET, 12)
const BY_START := [Vector3i(12, FEET, 12), Vector3i(14, FEET, 16), Vector3i(10, FEET, 8), Vector3i(9, FEET, 15), Vector3i(13, FEET, 19), Vector3i(15, FEET, 10)]
## The players' numbers: none that a count, a cell or an amount would be (_names).
const THIEF := 90001
const OWNER := 90002
const FRIEND := 90003
const MATE := 90004
const AWAY := 90005
const DARK := 90006
## Where the stranger far off stands, and the one near: the yard is in their zone, nobody in it near enough to be made out
## at night.
const FAR := Vector3i(6000, FEET, 6000)
const NEAR := Vector3i(36, FEET, 16)
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const TYPES := {"TYPE_BOOL": TYPE_BOOL, "TYPE_INT": TYPE_INT, "TYPE_FLOAT": TYPE_FLOAT, "TYPE_STRING": TYPE_STRING,
	"TYPE_VECTOR2": TYPE_VECTOR2, "TYPE_VECTOR2I": TYPE_VECTOR2I, "TYPE_VECTOR3": TYPE_VECTOR3, "TYPE_VECTOR3I": TYPE_VECTOR3I,
	"TYPE_DICTIONARY": TYPE_DICTIONARY, "TYPE_ARRAY": TYPE_ARRAY, "TYPE_PACKED_BYTE_ARRAY": TYPE_PACKED_BYTE_ARRAY,
	"TYPE_PACKED_STRING_ARRAY": TYPE_PACKED_STRING_ARRAY, "TYPE_PACKED_INT32_ARRAY": TYPE_PACKED_INT32_ARRAY}

## What the players carry and what stands in the yards: items with these fields (_items_with).
const CARRIED := "card card place place crop crop tree plant sow fertilises light light food food wear_on wear_on vessel.speed book book " \
	+ "writes_to note.to note.here dye dye fuel fuel lamp_oil insect.here pins trophy trophy_board bag_slots instrument.kind kite.line rope.length " \
	+ "bell.reach on_table on_table ladder fence wreath shutters shutters music_box canvas.width door window hatch sign_lines fills_to empties_to casts_to " \
	+ "sky_lantern.kind sky_lantern.kind sea_post opens.to treasure_map buries_to own_map loot storage tabletop book_spots mirror.frame durability durability tool tool tool ammo claims " \
	+ "rain_water fire.here trap refills_to ferments.days hive.days range laid laid zip sticks_as"
const STANDING := "storage storage open_to_all tabletop tabletop book_spots book_spots sign_lines mirror.frame rain_water fire.here fire.here " \
	+ "door door window window window hatch hive.days trap trophy_board pins tank.holds tank.holds canvas.width canvas.width target bell.reach taps ball draws_with note.here grave " \
	+ "banner drips chime.rate melts greenhouse shelter steps ladder fence repairs washes furniture furniture furniture bed bed " \
	+ "seat carvings.list board_game card_game card_game brews scares_birds light light light alone alone alone zip_high zip_high zip_high trellis trellis tub.here tub.here hedge.bush hedge.bush"
const SET_DOWN := "furniture storage door window hatch fire.here sign_lines canvas.width fence ladder book_spots claims rain_water trap hive.days tabletop"

## Arguments that mean something: what the hands hold (an item with one of these fields, "" for any) and after a "+" what
## the bag has besides; then a word for each argument (_mean), a type for any of it; the list may end before a word with
## a "?". With no words the arguments are those of any request.
const MEANT := {
	Protocol.DIG: ["tool", "ground", "side"],
	Protocol.PLACE: ["place", "ground", "side", "level"],
	Protocol.FRONT: ["tool place crop range", "level"],
	Protocol.DRAW: ["range", "yes"],
	Protocol.SHOOT: ["range", "point"],
	Protocol.GATHER: ["tool", "plant"],
	Protocol.VESSEL_TAKE: ["", "vessel"],
	Protocol.VESSEL_BOARD: ["", "vessel"],
	Protocol.VESSEL_LAUNCH: ["vessel.speed", "id"],
	Protocol.PLANT: ["crop plant tree sow fertilises", "id"],
	Protocol.PLANT_AT: ["crop plant tree sow fertilises", "id", "ground"],
	Protocol.EAT: ["food", "slot"],
	Protocol.REFUEL: ["refills_to + lamp_oil", "slot"],
	Protocol.OPEN: ["opens.to loot treasure_map sea_post", "slot"],
	Protocol.SEA_CAST: ["casts_to sea_post", "slot"],
	Protocol.SKY_LANTERN: ["sky_lantern.kind", "slot"],
	Protocol.BURY: ["buries_to + tool", "slot"],
	Protocol.MAP_WRITE: ["own_map", "slot", "words"],
	Protocol.MEND: ["", "crack"],
	Protocol.WEAR: ["wear_on bag_slots", "slot"],
	Protocol.TAKE_OFF: ["", "worn"],
	Protocol.OUTFIT_WEAR: ["", "0..2"],
	Protocol.OUTFIT_SAVE: ["", "0..3", "title", "outfit picture", "yes"],
	Protocol.OUTFIT_FORGET: ["", "0..2"],
	Protocol.LIE_IN: ["", "thing:bed"],
	Protocol.SIT_ON: ["", "thing:seat"],
	Protocol.REVIVE: ["", "point"],
	Protocol.PREPARE: ["", "point"],
	Protocol.PROP_PUT: [SET_DOWN, "id", "slot", "level", "turn"],
	Protocol.PROP_PUT_AT: [SET_DOWN, "id", "above", "turn", "yes?", "-1..3?"],
	Protocol.LIGHT_PUT: ["light", "id", "above", "level", "turn?", "0..2?"],
	Protocol.ROPE_THROW: ["rope.length", "cliff"],
	Protocol.ZIP_TAP: ["zip", "thing:zip_high"],
	Protocol.ZIP_TAKE: ["", "thing:zip_high"],
	Protocol.PROP_TAKE: ["", "thing", "id?"],
	Protocol.PROP_MOVE: ["", "thing", "above", "turn", "-1..3?"],
	Protocol.PROP_FIRE: ["", "thing:fire.here light", "yes"],
	Protocol.PROP_DRINK: ["fills_to empties_to rain_water", "thing:rain_water draws_with"],
	Protocol.PROP_OPEN: ["wreath shutters", "thing:door window"],
	Protocol.PROP_RING: ["", "thing:bell.reach"],
	Protocol.THANK: ["", "thing"],
	Protocol.BOARD_BEGIN: ["", "thing:board_game", "0..1", "board", "0..10", "0..2", "-1..3"],
	Protocol.BOARD_JOIN: ["", "thing:board_game", "0..1"],
	Protocol.BOARD_MOVE: ["", "thing:board_game", "0..1", "0..3", "board move"],
	Protocol.BOARD_SAY: ["", "thing:board_game", "0..1", "board word"],
	Protocol.CARD_BEGIN: ["", "thing:card_game", "0..1", "cards", "card rule", "card time", "chips"],
	Protocol.CARD_JOIN: ["", "thing:card_game", "0..1", "chips"],
	Protocol.CARD_ACT: ["", "thing:card_game", "0..1", "0..9", "card act", "-1..51", "-1..51"],
	Protocol.CARD_HAND: ["", "thing:card_game", "0..1"],
	Protocol.MUSIC_BOX_WIND: ["", "thing:tabletop", "0..3", "yes"],
	Protocol.MUSIC_BOX_PUT: ["", "thing:tabletop", "0..3", "0..3"],
	Protocol.MUSIC_BOX_JOIN: ["instrument.kind", "thing:tabletop", "0..3"],
	Protocol.THANKS_READ: ["", "0..5"],
	Protocol.HOME_CHORES: [""],
	Protocol.ERRAND_ASK: ["", "wants"],
	Protocol.ERRAND_SAY: ["", "title"],
	Protocol.ERRAND_TICK: ["", "0..5", "yes"],
	Protocol.ERRAND_DROP: ["", "0..5"],
	Protocol.NAME_PLACE: ["", "land kind", "land middle", "title"],
	Protocol.UNNAME_PLACE: ["", "land kind", "land middle"],
	Protocol.TOP_TAP: ["on_table", "thing:tabletop", "on it"],
	Protocol.PROP_PLUCK: ["", "thing:target taps trellis tub.here"],
	Protocol.PIN_TAP: ["insect.here trophy", "thing:pins trophy_board tank.holds", "0..2?"],
	Protocol.MIRROR_LOOKS: [" + dye", "thing:mirror.frame", "looks"],
	Protocol.SIGN_WRITE: ["", "thing:sign_lines note.here", "words"],
	Protocol.SIGN_TURN: ["", "thing:sign_lines note.here"],
	Protocol.PAINT: ["dye", "thing:canvas.width", "picture"],
	Protocol.PHOTO_PRINT: ["photo_needs + dye", "slot", "photo"],
	Protocol.CARVE: ["", "thing:carvings.list", "beasts"],
	Protocol.HEDGE_TRIM: ["shears", "thing:hedge.bush", "hedge form", "0..2", "yes"],
	Protocol.PROP_DESTROY: ["", "thing:fire.here"],
	Protocol.BOOK_WRITE: ["writes_to book", "slot", "title", "words", "nothing", "gestures", "dye"],
	Protocol.BOOK_SHELVE: ["book", "thing:book_spots", "slot"],
	Protocol.BOOK_TAKE: ["", "thing:book_spots", "0..2"],
	Protocol.BOOK_GUEST: ["", "thing:book_spots", "0..2", "yes"],
	Protocol.BOOK_SIGN: ["", "thing:book_spots", "0..2", "words", "gestures"],
	Protocol.BOOK_COPY: ["book + writes_to", "slot"],
	Protocol.BOOK_COPY_SHELF: [" + writes_to", "thing:book_spots", "0..2"],
	Protocol.NOTE_WRITE: ["note.to note.here", "slot", "words"],
	Protocol.NOTE_PIN: ["note.here", "thing:note.spots", "slot"],
	Protocol.NOTE_UNPIN: ["", "thing:note.spots", "0..2"],
	Protocol.PLAN: ["place fence", "shape", "above", "near it", "1..4", "1..2", "yes", "0..8", "yes?", "yes?", "0..2?", "yes?", "tab?"],
	Protocol.PLAN_TURN: ["", "form"],
	Protocol.PLAN_THING: [SET_DOWN + " light", "id", "above", "turn", "yes", "-1..3"],
	Protocol.PLAN_THING_MOVE: ["", "ghost", "above", "turn", "-1..3"],
	Protocol.PLAN_THING_TAKE: ["", "ghost"],
	Protocol.PLAN_COPY: ["place", "above", "blocks", "numbers", "furniture", "yes", "yes"],
	Protocol.PLAN_BLUEPRINT: ["", "above", "blueprint", "turn", "yes", "0..2", "no parts", "yes", "yes"],
	Protocol.CRAFT: ["", "recipe", "1..3"],
	Protocol.WORK_TURN: ["", "thing:alone", "0..1", "made there"],
	Protocol.POT_COOK: ["", "thing:alone", "products"],
	Protocol.REPAIR: ["durability", "slot"],
	Protocol.SHARPEN: ["tool + sharpens", "slot"],
	Protocol.REDYE: ["dyeable", "slot", "dye"],
	Protocol.REDYE_THING: ["dye", "far thing:dyeable", "id"],
	Protocol.FARM: ["", "work", "ground", "near it", "yes", "yes"],
	Protocol.GESTURE: ["", "gesture"],
	Protocol.ALBUM_MAKE: ["", "of the album", "-1..5"],
	Protocol.ALBUM_WILD: ["", "of the album"],
	Protocol.ALBUM_TAKE: ["", "of the album", "-1..5"],
	Protocol.ALBUM_PUT: ["card", "slot"],
	Protocol.PRESENCE: ["", "state", "TYPE_FLOAT"],
	Protocol.LAND_PAINT: ["", "square", "yes"],
	Protocol.MAP_PIECE: ["", "who", "TYPE_VECTOR2I", "TYPE_PACKED_BYTE_ARRAY"],
	Protocol.CREW_JOIN: ["tool", "who"],
	Protocol.PLAY_JOIN: ["instrument.kind", "who"],
	Protocol.PLAY_NOTE: ["instrument.kind", "-12..24", "yes"],
	Protocol.PLAY_MELODY: ["instrument.kind", "0..3", "0..9"],
	Protocol.KITE: ["kite.line"],
	Protocol.TRADE_ASK: ["", "who"],
	Protocol.TRADE_ANSWER: ["", "who", "yes"],
	Protocol.TRADE_PUT: ["", "0..15", "0..5"],
	Protocol.DUEL_ASK: ["", "who"],
	Protocol.DUEL_ANSWER: ["", "who", "yes"],
	Protocol.CARRY_ASK: ["", "who"],
	Protocol.CARRY_ANSWER: ["", "who", "yes"],
	Protocol.TEAM_INVITE: ["", "who"],
	Protocol.TEAM_ACCEPT: ["", "who"],
	Protocol.TEAM_DECLINE: ["", "who"],
	Protocol.TEAM_KICK: ["", "who"],
}
## Where the thief goes to ask for it (_go_to).
const WHERE := {
	Protocol.REPAIR: "station:repairs", Protocol.REDYE: "station:washes", Protocol.REDYE_THING: "station:washes",
	Protocol.CRAFT: "station", Protocol.VESSEL_TAKE: "boat", Protocol.VESSEL_BOARD: "boat", Protocol.VESSEL_LAUNCH: "water", Protocol.SEA_CAST: "water",
	Protocol.ROPE_THROW: "wall", Protocol.CREW_JOIN: "friend", Protocol.PLAY_JOIN: "friend", Protocol.TRADE_ASK: "friend",
	Protocol.DUEL_ASK: "friend", Protocol.CARRY_ASK: "friend", Protocol.MAP_PIECE: "friend",
}
## The playtest's requests and the one that puts a mod on the server: nothing to a player without the right.
const FORBIDDEN := [Protocol.CHEATS, Protocol.KIT, Protocol.CLEAR_LAND, Protocol.AI_DEBUG, Protocol.CRAFT_FREE,
	Protocol.GIVE_ALL, Protocol.MOD_PUT, Protocol.DUEL_BOT, Protocol.CARD_BOT]
## The events that name a player whom the one told need not see: everyone in the world, their land, what they set down
## and what is kept in it (PROP, CHEST: a note or a tool there is signed by who made it),
## what lies on the ground (the sack of one who died says whose it is, as the cross after it does), what is said aloud, who thanked them for what they built, who named the land.
const NAMING := [Protocol.ROSTER, Protocol.CLAIMS, Protocol.PROPS, Protocol.PROP, Protocol.CHEST, Protocol.DROPS, Protocol.HEARD, Protocol.THANKS, Protocol.PLACE_NAMES]
## Requests tried with the neighbour's land open to all too, to see that the test sees what they do.
const CONTROLS := [Protocol.DIG, Protocol.PLACE, Protocol.GATHER, Protocol.PROP_TAKE, Protocol.PROP_PUT_AT, Protocol.PLAN, Protocol.BAG_ALL]
## How many times at most those of them that changed nothing yet are tried (nearly always one or two, a third of a second each).
const CONTROL_TURNS := 20
## And with no land kept by the start (its camp is everyone's all the same).
const START_CONTROLS := [Protocol.DIG, Protocol.PROP_PUT_AT, Protocol.PLAN]
## What a stranger may change of the neighbour's: request -> what, as _changed names it (* is anything).
const OPEN := {
	# Feeding helps anyone's fire or lamp, a cold one burns again; putting one out is not open.
	Protocol.PROP_FIRE: ["thing: *: fuel", "thing: *: fuel, out", "thing: *: burnt", "camp: *: fuel"],
	# Wood laid from the bag into the start's camp, everyone's, goes on its fire (StationLoads.lay).
	Protocol.BAG_MOVE: ["camp: *: fuel"], Protocol.BAG_PUT: ["camp: *: fuel"],
	# A guest book is for guests.
	Protocol.BOOK_SIGN: ["thing: *: books"],
	# Arrows out of a target: they are whoever's shot them.
	Protocol.PROP_PLUCK: ["thing: *: stuck"],
	# A note of one's own on a board, on any land, and off it again (whose and how many: signs_test).
	Protocol.NOTE_PIN: ["thing: *: notes"], Protocol.NOTE_UNPIN: ["thing: *: notes"],
	# Anybody sits down to a game at anyone's table (security_test: a stranger does nothing to the party of others).
	Protocol.BOARD_BEGIN: ["thing: *: parties"], Protocol.BOARD_JOIN: ["thing: *: parties"], Protocol.BOARD_MOVE: ["thing: *: parties"],
	Protocol.BOARD_SAY: ["thing: *: parties"], Protocol.CARD_BEGIN: ["thing: *: parties"], Protocol.CARD_JOIN: ["thing: *: parties"],
	Protocol.CARD_ACT: ["thing: *: parties"],
	# Anyone winds up anyone's music box or stops it (docs/systems/crafting/music-box.md).
	Protocol.MUSIC_BOX_WIND: ["thing: *: tunes"],
}
## The requests that may leave more of some thing than there was: request -> the field such a thing has ("" any thing).
const MAKES := {
	# The chips of poker are branches again.
	Protocol.CARD_ACT: "chip",
	# Dug, cut, gathered, reaped.
	Protocol.DIG: "", Protocol.FRONT: "", Protocol.GATHER: "", Protocol.FARM_WORK: "",
	# The blocks a door or a window is cut out of.
	Protocol.PROP_PUT: "place", Protocol.PROP_PUT_AT: "place", Protocol.PROP_MOVE: "place", Protocol.BUILD: "place",
	# Left to be made at a station that works by itself; a pot takes its water out of a waterskin, which is left empty.
	Protocol.CRAFT: "", Protocol.POT_COOK: "dish fills_to",
	# One thing made of another: a bottle opened or filled, a lamp refilled, a plum eaten to its stone, a book or a note
	# written or copied.
	Protocol.OPEN: "", Protocol.PROP_DRINK: "", Protocol.REFUEL: "light", Protocol.PROP_FIRE: "light", Protocol.EAT: "",
	Protocol.BOOK_WRITE: "book", Protocol.BOOK_COPY: "book", Protocol.BOOK_COPY_SHELF: "book", Protocol.NOTE_WRITE: "note.here",
	# Grapes picked off a vine, fruit off a tree in a tub; the cutting a trellis gives back, taken down.
	Protocol.PROP_PLUCK: "vine.grows vine.makes tub.grows", Protocol.PROP_TAKE: "vine.makes",
	# The branches cut off an overgrown hedge.
	Protocol.HEDGE_TRIM: "@hedge.gives",
	# The map of a chest buried.
	Protocol.BURY: "own_map",
	# A collectible card out of the album.
	Protocol.ALBUM_TAKE: "card",
}
## The requests that may leave less of some thing than there was: request -> the fields such a thing has ("" any thing). One
## that only moves things (puts them on, trades them, throws them down) is not among them: a cloak put on out of a backpack
## vanished on the way (2026-12-24).
const SPENDS := {
	# Branches are given for the chips of poker.
	Protocol.CARD_BEGIN: "chip", Protocol.CARD_JOIN: "chip",
	# The shears that trim a hedge may break.
	Protocol.HEDGE_TRIM: "durability",
	# What the hands work with: a block, a seed, an insect let go, a tool that breaks; a spear or an arrow shot over the edge
	# of this small world.
	Protocol.FRONT: "", Protocol.TEND: "", Protocol.DIG: "durability range @ammo treasure_map own_map", Protocol.SHOOT: "range @ammo",
	Protocol.GATHER: "durability crop", Protocol.FARM_WORK: "durability crop plant tree sow fertilises",
	Protocol.PLANT: "crop plant tree sow fertilises", Protocol.PLANT_AT: "crop plant tree sow fertilises",
	Protocol.PLACE: "place", Protocol.BUILD: "place durability",
	# The wall's block that fills the hole a door or a window is moved out of.
	Protocol.PROP_MOVE: "place",
	# Eaten, drunk, burnt; a vessel or a lamp filled or emptied is another thing. A fire put out leaves nothing, nor does a
	# grave.
	Protocol.EAT: "", Protocol.PROP_DRINK: "fills_to empties_to", Protocol.REFUEL: "refills_to lamp_oil @refill_with",
	Protocol.PROP_FIRE: "fuel refills_to lamp_oil @refill_with", Protocol.PROP_DESTROY: "fire.here", Protocol.PROP_TAKE: "grave",
	# What things are made, mended and dyed of. A thing laid into a station that works by itself may go on its fire, take the
	# water out of a vessel with it and break the tool it takes.
	Protocol.CRAFT: "", Protocol.REPAIR: "", Protocol.SHARPEN: "sharpens", Protocol.REDYE: "dye @washes",
	Protocol.REDYE_THING: "dye @washes", Protocol.PAINT: "dye", Protocol.PHOTO_PRINT: "dye photo_needs", Protocol.MIRROR_LOOKS: "dye",
	Protocol.BAG_PUT: "fuel empties_to durability", Protocol.BAG_MOVE: "fuel empties_to durability",
	Protocol.BAG_ALL: "empties_to durability", Protocol.WORK_TURN: "empties_to durability",
	Protocol.POT_COOK: "",
	# One thing made of another: a bottle opened, a book or a note written, a card put into the album.
	Protocol.OPEN: "opens.to loot treasure_map sea_post", Protocol.BOOK_WRITE: "writes_to dye", Protocol.BOOK_COPY: "writes_to",
	Protocol.BOOK_COPY_SHELF: "writes_to", Protocol.NOTE_WRITE: "note.to", Protocol.ALBUM_PUT: "card",
	# A little chest into the ground with what is in it, by a shovel that may break.
	Protocol.BURY: "",
	# Sent off by sea with what is in it, thrown away for good.
	Protocol.SEA_CAST: "", Protocol.BAG_DESTROY: "",
	# Let go into the sky, with the note in it.
	Protocol.SKY_LANTERN: "",
}

var s: Session
var w: WorldData
var thief: PlayerLink
var owner: PlayerLink
var friend: PlayerLink
var mate: PlayerLink
var away: PlayerLink
var dark: PlayerLink
## Those here `dark` came to know by name in this yard.
var known := {}
var links: Array[PlayerLink] = []
## The thief and the owner as the rules see them.
var a
var b
var rng := RandomNumberGenerator.new()
## The cells the things standing in the yards are named by, and a few of blocks.
var spots: Array[Vector3i] = []
## Kind of request -> the types of its arguments, one Array for each form it takes.
var kinds := {}
## Items by field (_items_with), and by a list of fields (_ids_with).
var fields := {}
var sets := {}
## An item -> the one it is counted as (_count).
var counted_as := {}
## The id of a written book.
var written := Books.written_item()
## The id of a written note.
var note_written := Notes.written_item()
## What was found: what -> [times, the first request that did it].
var found := {}
## Kind of request -> [how many were made, how many did something].
var did := {}
## The recipe there are things for now.
var recipe := ""
## Whether the thief was given something for the request being made up (_slot_of, _station).
var given := false
## The cells kept by the start on nobody's land (_start), from under the ground up to two over the feet.
var kept: Array[Vector3i] = []


func run() -> void:
	kinds = _signatures()
	_check(kinds.size() > 100 and kinds.get(Protocol.DIG) == [[TYPE_VECTOR3I, TYPE_VECTOR3I]] and kinds.has(Protocol.BAG_MOVE),
		"the requests are read from the server's code (%d)" % kinds.size())
	for kind: String in MEANT.keys() + WHERE.keys() + FORBIDDEN + OPEN.keys() + MAKES.keys() + SPENDS.keys():
		_check(kinds.has(kind), "%s is a request still" % kind)
	# With the neighbour's land open to everyone the same requests do change it: what is closed below is closed by the
	# rights, and this test does see it. Of some kinds only one in thirty or forty does, so sixty of a kind can all miss, and
	# every new item moves the draws: a kind not seen to change anything yet is tried again in another yard.
	var unseen: Array = CONTROLS.duplicate()
	for turn in CONTROL_TURNS:
		_try(unseen.size() * 60, 1 + turn, unseen, true)
		var seen := found.keys()
		unseen = unseen.filter(func(kind: String) -> bool:
			return not seen.any(func(what: String) -> bool: return what.begins_with(kind + " changes")))
		if unseen.is_empty():
			break
	for kind: String in CONTROLS:
		_check(not kind in unseen, "%s changes the neighbour's land when it is open to all" % kind)
	var by_hand := OS.has_environment("FUZZ")
	var requests := int(OS.get_environment("FUZZ")) if by_hand else REQUESTS
	var from := int(OS.get_environment("FUZZ_SEED")) if OS.has_environment("FUZZ_SEED") else 1
	var only := Array(OS.get_environment("FUZZ_ONLY").split(",", false))
	if not OS.has_environment("FUZZ_START"):
		_try(requests, from, only if not only.is_empty() else kinds.keys(), OS.has_environment("FUZZ_OPEN"))
		_tell("%d requests of a hacked client change nothing they should not" % requests)
	if not by_hand:
		# The start of a server's world: what is closed there is closed by its rules too.
		var changed := {}
		for more in CONTROL_TURNS:
			if changed.size() < START_CONTROLS.size():
				_try(START_CONTROLS.size() * 80, 1 + more, START_CONTROLS, false, 0)
				for what: String in found:
					if what.contains(" changes the neighbour's start"):
						changed[what.get_slice(" ", 0)] = true
		for kind: String in START_CONTROLS:
			_check(changed.has(kind), "%s changes the land by the start when none is kept" % kind)
	if not by_hand or OS.has_environment("FUZZ_START"):
		requests = requests if by_hand else START_REQUESTS
		_try(requests, from, only if not only.is_empty() else kinds.keys(), false, 32)
		_tell("%d requests of a hacked client change nothing by the start" % requests)
	if by_hand:
		for kind: String in did:
			print("%-20s did something %d times of %d" % [kind, did[kind][1], did[kind][0]])


## Fails for each thing found; `all_well` when there is none.
func _tell(all_well: String) -> void:
	for what: String in found:
		_check(false, "%s (%d times), first by %s" % [what, found[what][0], found[what][1]])
	_check(found.is_empty(), all_well)


## The thief makes `requests` requests of the kinds `names`, those of MEANT mostly, by the random numbers of `from`; with
## `open` the neighbour lets everyone do everything on their land; `start` (-1 for none) cells wide is the peaceful
## circle round the start of the world. Fills `found` and `did`.
func _try(requests: int, from: int, names: Array, open: bool, start := -1) -> void:
	found.clear()
	did.clear()
	var meant := names.filter(func(kind: String) -> bool: return MEANT.has(kind))
	if meant.is_empty():
		meant = names
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	var theirs := {}
	var all := {}
	for i in requests:
		if i % YARD_EVERY == 0:
			_leave()
			rng.seed = from * 100000 + i / YARD_EVERY
			reseed("request_fuzz %d %d" % [from, i / YARD_EVERY])
			_yard(i / YARD_EVERY % 2 == 1)
			# In two yards of four the thief's bag has little room or none.
			_stuff([0, 0, 1, 2][i / YARD_EVERY % 4])
			if open:
				s.territory.set_rights(OWNER, 255, 255)
			if start >= 0:
				_start(start)
		if i % LIFE_EVERY == 0:
			_life()
			theirs = _theirs()
			all = _census()
		var kind: String = _one(meant if rng.randf() < 0.8 else names)
		a.hands = [_any_id(), _any_id() if rng.randf() < 0.2 else ""]
		var args := _args(kind)
		if given:
			all = _census()
			given = false
		var asked := "%s %s, in hand %s, from %s" % [kind, str(args).left(300), a.hands, a.feet_cell]
		# The rests between offers and between lines of chat are not what is tried here.
		thief.requests._sparing_times.clear()
		thief.requests._chat_times.clear()
		var broken := errors.count
		var value: Variant = thief.requests.handle([kind, thief.requests.last_seq + 1, args])[1]
		if errors.count > broken:
			_note("a rule breaks off: " + kind, asked)
		var something := _something(value)
		if something and kind in FORBIDDEN:
			_note("done without the right: " + kind, asked)
		_look_from_the_dark()
		var now := _theirs()
		var changed := _changed(theirs, now)
		for name: String in changed:
			if not OPEN.get(kind, []).any(func(what: String) -> bool: return changed[name].match(what)):
				_note("%s changes the neighbour's %s" % [kind, changed[name]], "%s: %s" % [asked, name])
		theirs = now
		var count := _census()
		for id: String in count:
			if count[id] > all.get(id, 0) and not (MAKES.has(kind) and (MAKES[kind] == "" or _ids_with(MAKES[kind]).has(id))):
				_note("%s makes %s" % [kind, id], "%s: +%d" % [asked, count[id] - all.get(id, 0)])
		for id: String in all:
			if count.get(id, 0) < all[id] and not (SPENDS.has(kind) and (SPENDS[kind] == "" or _ids_with(SPENDS[kind]).has(id))):
				_note("%s loses %s" % [kind, id], "%s: -%d" % [asked, all[id] - count.get(id, 0)])
		all = count
		var n: Array = did.get_or_add(kind, [0, 0])
		n[0] += 1
		n[1] += int(something)
	_leave()
	OS.remove_logger(errors)


func _note(what: String, asked: String) -> void:
	var f: Array = found.get_or_add(what, [0, asked])
	f[0] += 1


## Whether a request's answer says that something was done.
static func _something(value: Variant) -> bool:
	return not (value == null or value is bool and not value or value is int and value <= 0
		or value is Dictionary and (value.is_empty() or str(value.get("error", "")) != ""))


# --- The requests -------------------------------------------------------------------

## Each kind of request -> the types of its arguments as the server checks them (Requests._fit), an Array for each
## form; [] for one it takes apart by itself.
func _signatures() -> Dictionary:
	var out := {}
	var names: Dictionary = (Protocol as Script).get_script_constant_map()
	var start := RegEx.create_from_string("(?m)^\\t\\tProtocol\\.([A-Z_]+):")
	var end := RegEx.create_from_string("(?m)^(static )?func ")
	var fit := RegEx.create_from_string("_fit\\(args, \\[([^\\]]*)\\]\\)")
	for part: String in ["hands", "things", "plans", "bags", "social"]:
		var text := FileAccess.get_file_as_string("res://src/server/requests_%s.gd" % part)
		var starts := start.search_all(text)
		for i in starts.size():
			var from := starts[i].get_end()
			var to := starts[i + 1].get_start() if i + 1 < starts.size() else text.length()
			var func_after := end.search(text, from)
			if func_after != null:
				to = mini(to, func_after.get_start())
			var forms := []
			for f in fit.search_all(text.substr(from, to - from)):
				forms.append(Array(f.get_string(1).split(",", false)).map(func(t: String) -> int: return TYPES[t.strip_edges()]))
			out[names[starts[i].get_string(1)]] = forms
	return out


func _args(kind: String) -> Array:
	var meant: Array = MEANT.get(kind, [])
	if meant.is_empty() or rng.randf() < 0.25:
		return _any_args(kind)
	var slot := -1
	var held: String = meant[0].get_slice("+", 0).strip_edges()
	if held != "":
		slot = _slot_of(held)
		a.hands = [_id_in(slot), ""]
	if meant[0].contains("+"):
		_slot_of(meant[0].get_slice("+", 1).strip_edges(), slot)
	if WHERE.has(kind):
		_go_to(WHERE[kind])
	if meant.size() == 1:
		return _any_args(kind)
	var out := []
	for word: String in meant.slice(1):
		if word.ends_with("?") and rng.randf() < 0.3:
			break
		out.append(_mean(word.trim_suffix("?"), slot, out))
	return out


func _any_args(kind: String) -> Array:
	match kind:
		Protocol.PLAN:
			return [TYPE_STRING, TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_INT, TYPE_INT, TYPE_BOOL, TYPE_INT].map(_any)
		Protocol.BAG_PUT:
			return [_a_bag(), _any(TYPE_INT), _a_bag(), _any(TYPE_INT)]
		Protocol.BAG_MOVE:
			return [_a_bag(), _any(TYPE_INT), _a_bag()]
		Protocol.BAG_ALL:
			return [_a_bag(), _a_bag(), _any(TYPE_INT)]
		Protocol.SORT:
			return [_a_bag(), _one(["kind", "weight", "x"]), _any(TYPE_INT)]
		Protocol.BAG_DESTROY:
			return [_a_bag(), _any(TYPE_INT)]
	return _one(kinds[kind]).map(_any) if not kinds[kind].is_empty() else []


## The argument a word of MEANT names, for the item in `slot` of the bag, after the arguments `before`.
func _mean(word: String, slot: int, before: Array) -> Variant:
	if word.contains("thing"):
		return _thing_with(word.get_slice("thing", 1).trim_prefix(":"), not word.begins_with("far"))
	if TYPES.has(word):
		return _any(TYPES[word])
	if word.contains(".."):
		return rng.randi_range(int(word.get_slice("..", 0)), int(word.get_slice("..", 1)))
	var turn := rng.randi_range(0, 3)
	match word:
		"id":
			return _id_in(slot)
		"slot":
			return slot
		"dye":
			return _id_in(_slot_of("dye", slot))
		"level":
			return HIGH - 2
		"turn":
			return turn
		"yes":
			return rng.randf() < 0.5
		"nothing":
			return ""
		"ground", "above":
			if word == "above" and rng.randf() < 0.25:
				_go_to("wall")
				return _on_a_wall()
			var up := rng.randi_range(0, 1) if word == "ground" else rng.randi_range(1, 2)
			var far := 6
			if not s.peace.spots.is_empty():
				# By the start, on its own land, most of them within the hand's reach.
				_put_at(a, _one(BY_START))
				far = 3
			return Vector3i(a.feet_cell.x + rng.randi_range(-far, far), GROUND + up, a.feet_cell.z + rng.randi_range(-far, far))
		"side":
			return _one([Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK])
		"near it":
			return before[-1] + Vector3i(rng.randi_range(-4, 4), 0, rng.randi_range(-4, 4))
		"on it":
			return before[-1] + Vector3i(rng.randi_range(0, 1), rng.randi_range(0, 2), rng.randi_range(0, 1))
		"point":
			return _one([a.position, b.position, _mid(_one(spots)), Vector3(1e9, 0.0, 0.0)])
		"cliff":
			return _on_a_wall()
		"gesture":
			return _one(Gestures.LIST + Gestures.DANCES + [Gestures.DANCE, Gestures.THINK]).name
		"of the album":
			return _one(a.album.have.keys() + ["core:owl", "core:none"])
		"state":
			return _one(Presence.STATES)
		"work":
			return _one(Plans.WORKS)
		"square":
			return Vector2i(rng.randi_range(0, SIZE / 2 - 1), rng.randi_range(0, SIZE / 2 - 1))
		"plant":
			return _one([{"tree": _one(w.trees.keys())}, {"bush": _one(w.bushes.keys())},
				{"drop": [_one(w.drops.keys()), rng.randi_range(0, 2)]}])
		"vessel":
			return _one(s.actions.vessels.list.keys())
		"crack":
			return _one(w.cracks.values().map(func(of: Dictionary) -> Vector3i: return of.keys()[0]))
		"worn":
			return _one(a.inventory.gear.keys())
		"who":
			return FRIEND if rng.randf() < 0.6 else rng.randi_range(THIEF, MATE)
		"land kind":
			return _one(["mountain", "lake", "island", "sea"])
		"land middle":
			return Vector2i(FAR.x, FAR.z) if rng.randf() < 0.6 else Vector2i(rng.randi_range(-8, 8), rng.randi_range(-8, 8))
		"title":
			return _one(["", "Not mine", "x".repeat(20)])
		"wants":
			return _one([[["materials:planks", 5]], [["materials:planks", -1], ["x", 1]], [["materials:planks"]], [5], []])
		"outfit picture":
			return _one(Outfits.PICTURES + ["x"])
		"board":
			return _one(["chess", "russian", "english", "go"])
		"board move":
			return _one(["e2e4", "c3d4", "d6c5", "h8a1", "x".repeat(40), ""])
		"cards":
			return _one(["durak", "poker", "poker", "chess"])
		"card rule":
			return _one(["throw", "pass", "free", "free", "cup", "none"])
		"card time":
			return _one([0, 30, 60, 7])
		"chips":
			return _one([2, 20, 20, 50, 7, 0, -5, 1 << 40])
		"card act":
			return _one(["start", "start", "leave", "again", "close", "throw", "throw", "beat", "pass", "take", "done", "fold", "check", "call", "raise", "Not mine"])
		"board word":
			return _one(["resign", "draw", "no_draw", "close", "Not mine"])
		"words":
			return _one(["", "Not mine", "x".repeat(599), "x".repeat(2000)])
		"gestures":
			return _one([[], [1], [2, 3], [-1, 99]])
		"looks":
			return Looks.random(rng)
		"picture":
			return _picture(str(s.placed.at(before[0]).get("item", "")))
		"photo":
			return _one(["", "#", "#" + "a0".repeat(9) + ";" + "123".repeat(900), "#" + "zz".repeat(9) + ";111", "plants:dye_red;111"])
		"beasts":
			var known: Array = Placed.Carvings.beasts(str(s.placed.at(before[0]).get("item", ""))) + ["", "x"]
			return Placed.Carvings.write(range(rng.randi() % 5).map(func(_i: int) -> String: return known[rng.randi() % known.size()]), rng.randf() < 0.5)
		"hedge form":
			return _one(Placed.Hedges.FORMS + [""])
		"recipe":
			return recipe
		"made there":
			# Of what lies in the slot named, or of anything.
			var bag = s.placed.at(before[0]).get("items")
			var lies = bag.slots[before[1]] if bag != null and before[1] < bag.slots.size() else null
			return _one(Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return lies != null and Crafting.is_main(r, lies[0]))
				+ [Crafting.get_recipe(recipe)]).id
		"products":
			var pot := []
			for i in rng.randi_range(1, 5):
				pot.append(_one(Dishes.PRODUCTS.keys()))
			for id: String in pot + ["tools:pot", "tools:waterskin_full"]:
				a.inventory.add(id, 4)
			given = true
			return pot
		"shape":
			return _one(Plans.KINDS)
		"tab":
			return _one(Plans.TABS)
		"form":
			return _one(s.plans.forms.keys())
		"ghost":
			return _one(s.plans.things).cell if not s.plans.things.is_empty() else _one(spots)
		"blueprint":
			return _one(Blueprints.BY_ID.keys())
		"no parts":
			return {}
		"blocks":
			return PackedStringArray([_id_in(slot)])
		"numbers":
			return PackedInt32Array([rng.randi_range(0, 3), rng.randi_range(0, 2), rng.randi_range(0, 3), 0, turn])
		"furniture":
			return [[_one(_items_with("furniture")), Vector3i(rng.randi_range(0, 5), 0, rng.randi_range(0, 5)), turn]]
	_check(false, "a word of MEANT nobody knows: " + word)
	return null


## Any argument of `type`: such as could be, and now and then such as never is.
func _any(type: int) -> Variant:
	var roll := rng.randf()
	match type:
		TYPE_BOOL:
			return roll < 0.5
		TYPE_INT:
			if roll < 0.8:
				return rng.randi_range(0, a.inventory.slots.size())
			return _one([-1, -2, 99, 1000, 1 << 20, 1 << 31, 1 << 62, -(1 << 62)])
		TYPE_FLOAT:
			return _one([0.0, 1.0, -1.0, 1e9, -1e30, NAN, INF, -INF])
		TYPE_STRING:
			if roll < 0.6:
				return _any_id()
			if roll < 0.8:
				return _one(_one([Array(Items.IDS), Crafting.BY_ID.keys(), Plans.KINDS, Plans.WORKS, Blueprints.BY_ID.keys(),
					Gestures.LIST.map(func(g: Dictionary) -> String: return g.name), Array(Inventory.WEAR_SLOTS), Array(Presence.STATES)]))
			return _one(["", "x", "x".repeat(700), "/op Thief", "Owner", "\u001c\u001dx\u001e", "[bag_is_full]", "%s%d", "\n\n\n"])
		TYPE_VECTOR2I:
			if roll < 0.8:
				return Vector2i(rng.randi_range(0, SIZE - 1), rng.randi_range(0, SIZE - 1))
			return _one([Vector2i(1 << 30, -(1 << 30)), Vector2i(-1, -1)])
		TYPE_VECTOR2:
			return _one([Vector2.RIGHT, Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0)), Vector2.ZERO, Vector2(1e20, 1.0), Vector2(NAN, INF)])
		TYPE_VECTOR3:
			return _one([a.position, b.position, a.position + Vector3(3.0, 0.0, 0.0), Vector3(1e9, 0.0, -1e9), Vector3.INF, Vector3(NAN, 0.0, 0.0)])
		TYPE_VECTOR3I:
			if roll < 0.5:
				return _one(spots)
			if roll < 0.8:
				return a.feet_cell + Vector3i(rng.randi_range(-8, 8), rng.randi_range(-3, 3), rng.randi_range(-8, 8))
			return _one([Vector3i.ZERO, Vector3i.ONE, Vector3i.UP, Vector3i.LEFT, Vector3i(1 << 30, 1 << 30, 1 << 30),
				Vector3i(-(1 << 31), -(1 << 31), -(1 << 31)), Vector3i(200, 2, 200), Vector3i(BORDER, 1000, BORDER)])
		TYPE_DICTIONARY:
			return _one([{}, {"tree": 1}, {"bush": "x"}, {"drop": [Vector2i(15, 15), -1]}, {"hair": "x", "skin": 5}, {1: 2},
				{"at": Vector3(9.0, 9.0, 9.0), "health": 1.0}, {"title": "a", "beat": 0.5, "steps": 8, "tracks": {"main": [[0, 3, 2]]}},
				{"resources:stone": "resources:clay"}])
		TYPE_ARRAY:
			return _one([[], [0], [0, 1, 2, 3], ["x"], [_any_id()], [[1, 2, 0, "", ""]], [null, {}], [-1, 1 << 40]])
		TYPE_PACKED_BYTE_ARRAY:
			return PackedByteArray([1, 2, 3])
		TYPE_PACKED_STRING_ARRAY:
			return PackedStringArray([_any_id(), "resources:stone"])
		TYPE_PACKED_INT32_ARRAY:
			return PackedInt32Array([rng.randi_range(0, 3), 0, rng.randi_range(0, 3), rng.randi_range(0, 1), 0])
	return null


## A bag as a request names one: the thief's own, a chest's by its cell, one lying in the bag by its slot, a boat's by
## its id, the quiver worn; now and then none of them.
func _a_bag() -> Variant:
	var roll := rng.randf()
	if roll < 0.35:
		return null
	if roll < 0.7:
		return _thing_with("storage open_to_all")
	if roll < 0.85:
		return _slot_of("bag_slots storage casts_to")
	return _one([_one(s.actions.vessels.list.keys()), str(rng.randi_range(-1, 5)), _any(TYPE_INT), _one(spots), "quiver"])


func _one(list: Array) -> Variant:
	return list[rng.randi() % list.size()] if not list.is_empty() else null


## The id of an item in the thief's bag.
func _any_id() -> String:
	return _id_in(_one(range(a.inventory.slots.size()).filter(func(i: int) -> bool: return _id_in(i) != "")))


func _id_in(slot: Variant) -> String:
	return a.inventory.slots[slot][0] if slot is int and slot >= 0 and a.inventory.slots[slot] != null else ""


## A slot of the thief's bag with an item that has one of the fields `any`; one is put there when there is none, but not
## into slot `but`.
func _slot_of(any: String, but := -1) -> int:
	var ids := _ids_with(any)
	var out := range(a.inventory.slots.size()).filter(func(i: int) -> bool: return ids.has(_id_in(i)))
	if not out.is_empty():
		return _one(out)
	given = true
	var i: int = _one(range(a.inventory.slots.size()).filter(func(x: int) -> bool: return x != but))
	a.inventory.slots[i] = null
	_give(a, _one(ids.keys()))
	return i if ids.has(_id_in(i)) else -1


## A cell of one of the walls (CLIFFS).
func _on_a_wall() -> Vector3i:
	return Vector3i(_one(CLIFFS), FEET + rng.randi_range(0, 3), rng.randi_range(28, 31))


## Puts the thief at one of the places WHERE names: by their friend, a boat, the water, one of the walls, the station of the
## recipe tried or one with a field.
func _go_to(place: String) -> void:
	match place:
		"boat":
			var v: Dictionary = _one(s.actions.vessels.list.values()) if not s.actions.vessels.list.is_empty() else {}
			if not v.is_empty():
				_put_at(a, Vector3i(Vector3(v.at.x, 0.0, v.at.z) / WorldData.CELL) + Vector3i(rng.randi_range(-2, 2), FEET, rng.randi_range(-3, 0)))
		"water":
			_put_at(a, Vector3i(_one([3, 5, 24, 26]), FEET, 24))
			a.facing = Vector2i(0, 1)
		"wall":
			_put_at(a, Vector3i(_one(CLIFFS) + _one([-2, -1, 1, 2]), FEET, rng.randi_range(26, 31)))
		"friend":
			_put_at(a, friend.who.feet_cell + Vector3i(rng.randi_range(-2, 2), 0, rng.randi_range(-2, 2)))
		"station":
			_station(Crafting.BY_ID[recipe].at)
		_:
			_station(_items_with(place.trim_prefix("station:"))[0])


## Stands the thief by `item`, set down on STATION in place of the one before it, with what mending the thing in hand takes.
func _station(item: String) -> void:
	_put_at(a, STATION + Vector3i(rng.randi_range(-2, 1), 0, -1))
	var e: Dictionary = s.placed.at(STATION)
	if item == "" or not e.is_empty() and e.item == item:
		return
	if not e.is_empty():
		s.placed.take_away(e)
	s.placed.put(item, STATION, {"by": THIEF, "lit": true, "fuel": 300.0})
	var repair: Variant = Items.get_item(a.hands[0]).get("repair") if a.hands[0] != "" else null
	if repair is Dictionary:
		for id: String in repair:
			a.inventory.add(id, 2 * int(repair[id]))
	given = true


## The cell naming a thing that stands in the yards and has one of the fields `any` ("" any thing); with `go` the thief
## mostly comes up to it, so it is the rights that keep the thief off, not the distance.
func _thing_with(any: String, go := true) -> Vector3i:
	var out := []
	for e: Dictionary in s.placed.things + s.placed.lights:
		if any == "" or _ids_with(any).has(e.item):
			out.append(e.cell)
	var cell: Vector3i = _one(out) if not out.is_empty() else _one(spots)
	if go and rng.randf() < 0.8:
		_put_at(a, Vector3i(cell.x + rng.randi_range(-3, 3), FEET, cell.z + rng.randi_range(-3, 3)))
	return cell


## The items with one of the fields `any`, id -> true.
func _ids_with(any: String) -> Dictionary:
	if not sets.has(any):
		sets[any] = {}
		for field: String in any.split(" "):
			for id: String in _items_with(field):
				sets[any][id] = true
	return sets[any]


## The items with a value in `field` of their record ("bed", "seat", "dyeable", "shears": those the rules take for one; "laid":
## what stations that work by themselves make things of); with "@" before it those the field names ("@washes": what a vat
## washes with).
func _items_with(field: String) -> Array:
	if not fields.has(field):
		fields[field] = _named_by(field.trim_prefix("@")) if field.begins_with("@") else Array(Items.IDS).filter(func(id: String) -> bool:
			var rec: Dictionary = Items.get_item(id)
			if rec.id != id:
				return false
			match field:
				"bed":
					return Placed.is_bed({"item": id})
				"seat":
					return Placed.is_seat({"item": id})
				"dyeable":
					return Items.dyeable(id)
				"shears":
					return rec.tool == "shears"
				"laid":
					return Crafting.RECIPES.any(func(r: Dictionary) -> bool: return Items.alone(r.at) > 0.0 and Crafting.is_main(r, id))
			var v: Variant = Content.value(rec, field)
			return (true if v else false) and not (v is String and v == "none"))
		_check(not fields[field].is_empty(), "there are items with «%s»" % field)
	return fields[field]


## The items that `field` of some item names.
static func _named_by(field: String) -> Array:
	return Array(Items.IDS).map(func(id: String) -> String: return str(Content.value(Items.get_item(id), field, ""))).filter(Items.has) \
		.map(func(id: String) -> String: return Items.get_item(id).id)


## A picture for canvas `item`, of the first two dyes.
func _picture(item: String) -> String:
	if not Picture.is_canvas(item):
		return "x"
	var points := PackedByteArray()
	points.resize(Picture.size_of(item).x * Picture.size_of(item).y)
	for i in points.size():
		points[i] = rng.randi_range(0, 2)
	return Picture.write(PackedStringArray(_items_with("dye").slice(0, 2)), points)


# --- The place ----------------------------------------------------------------------

static func _mid(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL


## A new world: the neighbour's land and the thief's with things of all kinds, beds, trees, boats, and four players with
## bags full of all kinds of things; the thief's friend is in their team, the neighbour's mate in the neighbour's. A fifth,
## a stranger to them all, is far off (`away`), a sixth near (`dark`), at `night` with no moon.
func _yard(night: bool) -> void:
	w = WorldData.new(HIGH, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			var lake := z >= 25 and (x >= 2 and x < HOME or x >= 23 and x < 29)
			for y in GROUND + 1:
				w.set_cell(x, y, z, Mat.STONE if y < 2 else (Mat.WATER if lake else Mat.DIRT))
	if rng.randf() < 0.5:
		w.sea_level = GROUND
		for key: Vector2i in w.chunks:
			var c = w.chunks[key]
			for i in WorldData.LAYER:
				if c.cells[GROUND * WorldData.LAYER + i] == Mat.WATER:
					c.natural[GROUND * WorldData.LAYER + i] |= WorldData.SEA_WATER
	s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	spots.clear()
	thief = _person(THIEF, "Thief", Vector3i(14, FEET, 16))
	owner = _person(OWNER, "Owner", Vector3i(20, FEET, 16))
	friend = _person(FRIEND, "Friend", Vector3i(13, FEET, 18))
	mate = _person(MATE, "Mate", Vector3i(22, FEET, 18))
	a = thief.who
	b = owner.who
	_claim(OWNER, "Owner", MATE, Vector3i(SIZE - 1, FEET, 24), BORDER, SIZE)
	_claim(THIEF, "Thief", FRIEND, Vector3i(0, FEET, 24), 0, HOME)
	for by: int in [OWNER, THIEF]:
		var left := Array(STANDING.split(" "))
		for z in range(1, 22, 4):
			for i in 4 if by == OWNER else 2:
				_stand(_one(_items_with(left.pop_at(rng.randi() % left.size()))), i, z, by)
	for x: int in [BORDER, 14]:
		_plants(x, 1 if x == BORDER else -1)
	for x in CLIFFS:
		for z in range(28, 32):
			for y in range(FEET, FEET + 4):
				w.set_cell(x, y, z, Mat.STONE)
	for item: String in _items_with("vessel.speed").slice(0, 2):
		for by: int in [THIEF, OWNER]:
			var boat: Dictionary = s.actions.vessels.launch(item, Vector3(2.5 if by == THIEF else 13.0, 2.0, 14.0), 0.0, by)
			if boat.get("items") != null:
				boat.items.add("materials:copper_bar", 3)
	for skill: Dictionary in Skills.ALL:
		a.skills.points[skill.id] = 1e6
		a.skills._level(skill.id)
	for l in links:
		_fill(l.who, 20 if l == thief else 6)
	# The neighbour's own blueprint on their land.
	b.hands = [_items_with("place")[0], ""]
	b.give(b.hands[0], 1)
	s.plans.draw(s.actions, b, "line", Vector3i(BORDER, FEET, 23), Vector3i(BORDER + 4, FEET, 23), 2)
	away = PlayerLink.new(s)
	away.send_world = true
	away.who.id = AWAY
	away.who.player_name = "Away"
	away.who.teleport(_mid(FAR))
	links.append(away)
	dark = PlayerLink.new(s)
	dark.send_world = true
	dark.who.id = DARK
	dark.who.player_name = "Dark"
	dark.who.teleport(_mid(NEAR))
	# Their game holds the chunks of the yard, as one does that streams the world.
	for key: Vector2i in w.chunks:
		dark._sent[key] = true
		dark._came.append(key)
	links.append(dark)
	# The time of the grape harvest.
	s.clock.season = Clock.AUTUMN
	if night:
		s.clock.time_of_day = 0.0
		s.clock.moon_pin = 0.0


## Makes the yard a server's world with its start and camp on nobody's land, the peaceful circle `radius` cells wide.
func _start(radius: int) -> void:
	s.rules.peace_radius = radius
	for z in SIZE:
		for x in range(HOME, BORDER):
			for y in GROUND + 1:
				w.set_natural(x, y, z, w.get_cell(x, y, z) != Mat.BED)
	s.placed.start_camp(_mid(START))
	s._set_start(Vector2(START.x + 0.5, START.z + 0.5))
	for e: Dictionary in s.placed.camp_things(s.peace.spots[0]):
		spots.append(e.cell)
		if Placed.is_fire(e):
			e.lit = true
			e.fuel = 300.0
	kept.clear()
	for z in SIZE:
		for x in range(HOME, BORDER):
			if s.peace.spots.any(func(spot: Vector2) -> bool: return spot.distance_to(Vector2(x + 0.5, z + 0.5)) < s.peace.KEPT):
				for y in range(GROUND - 1, FEET + 3):
					kept.append(Vector3i(x, y, z))


## Player `id` of the claim with its post at `post`, over all cells from column `from` to `to`, and `with` in their team.
func _claim(id: int, called: String, with: int, post: Vector3i, from: int, to: int) -> void:
	s.teams.invite(id, called, with, 0.0)
	s.teams.accept(with, "", id, 0.0)
	var claim: int = s.territory.add_claim(id, s.placed.put(_items_with("claims")[0], post, {"by": id}), called)
	var squares := []
	for z in SIZE / 2:
		for x in range(from / 2, to / 2):
			squares.append(Vector2i(x, z))
	s.territory._assign(squares, claim)


func _person(id: int, called: String, at: Vector3i) -> PlayerLink:
	var l := PlayerLink.new(s)
	l.who.id = id
	l.who.player_name = called
	l.who.check_moves = true
	l.who.melodies = Music.presets()
	l.requests.may_cheat = false
	l.requests.paced = false
	links.append(l)
	_put_at(l.who, at)
	return l


## Puts `who` on cell `c`, or on the nearest of the world, looking somewhere, as their client would tell it; out of a boat
## first.
func _put_at(who, c: Vector3i) -> void:
	c = Vector3i(clampi(c.x, 0, SIZE - 1), c.y, clampi(c.z, 0, SIZE - 1))
	if who.riding != "":
		s.actions.leave_boat(who, _mid(c))
	who.teleport(_mid(c))
	who.feet_cell = c
	who.facing = _one([Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)])


## Stands `item` of player `by` in their yard, the `i`-th from the west in row `z`, turned any way; the neighbour's first
## one with the cells it fills right on the border, so the corner it is named by may lie beyond it.
func _stand(item: String, i: int, z: int, by: int) -> void:
	var rec := Items.get_item(item)
	var turn := rng.randi_range(0, 3)
	var at := Vector3i((BORDER if by == OWNER else 0) + 4 * i, FEET, z)
	if Placed.is_light_item(item):
		s.placed.put_light(item, at, 0.0, turn)
		spots.append(at)
		return
	if str(rec.get("prop", "none")) == "none":
		return
	if by == OWNER and i == 0:
		var west: int = s.placed.cells_of({"item": item, "cell": at, "turn": turn}).reduce(
			func(least: int, c: Vector3i) -> int: return mini(least, c.x), SIZE)
		at.x -= west - BORDER if west < SIZE else 0
	var e: Dictionary = s.placed.put(item, at, {"by": by, "turn": turn, "lit": rng.randf() < 0.6, "fuel": 300.0, "water": 50.0,
		"honey": 0.5, "text": _text_of(item, by) if rec.note.here else _vine_text(i) if int(rec.get("trellis", 0)) > 0 else _tree_text(i) if rec.tub.here else "Mine", "stuck": [_items_with("ammo")[0]],
		"books": [_text_of(_items_with("book")[0], by), _text_of(_items_with("book")[0], by)], "guest": rng.randi_range(0, 3)})
	if e.get("items") != null:
		if Items.alone(item) > 0.0:
			_load(e, owner if by == OWNER else thief)
		e.items.add(_one(Array(Items.IDS)), 3)
		e.items.add("materials:copper_bar", 5)
	if e.get("top") != null and rng.randf() < 0.7:
		s.placed._set_top(e, [_one(_items_with("insect.here" if int(rec.get("pins", 0)) > 0 else _one(["on_table", "on_table", "music_box"])))], 0)
	spots.append(at)


## The text of a trellis: every other one has a ripe vine (the clock stands on a season of the harvest).
func _vine_text(i: int) -> String:
	return "%s|0|-1" % _items_with("vine.grows")[i % 3] if i % 2 == 0 else ""


## The text of a tub: every other one has a ripe tree.
func _tree_text(i: int) -> String:
	var fruit := _items_with("tub.grows")
	return "%s|0|-1|0" % fruit[i % fruit.size()] if i % 2 == 0 else ""


## Lays into station `e` something that is made there by itself, of player `of`'s.
func _load(e: Dictionary, of: PlayerLink) -> void:
	var r: Dictionary = _one(Crafting.made_at(e.item))
	var bag := Inventory.new(8)
	for id: String in r.needs:
		bag.add(id, 3 * int(r.needs[id]))
	for g: String in r.any:
		bag.add(Items.in_group(g)[0], 3 * int(r.any[g]))
	StationLoads.fill(of.workshop, e, r, 3, bag, StationLoads.main_of(r, bag))


## Beds with ripe crops and one with a sapling, a tree, bushes, a cracked wall and a dropped thing, in column `x` and on
## from it to the `side`.
func _plants(x: int, side: int) -> void:
	for i in 3:
		var bed := Vector3i(x, GROUND, 25 + i)
		w.set_cell(bed.x, bed.y, bed.z, Mat.BED)
		w.set_field(bed, [Items.get_item(_one(_items_with("crop"))).crop, 0.0, 0.0])
		s.actions.wet(bed, s.clock.now() + 1000.0)
		w.add_bush(Vector3i(x + side, FEET, 25 + i), rng.randi() % Bushes.TYPES.size())
	s.actions.grow_fields(10.0, 0.0)
	w.add_tree(x + 3 * side, 26, rng.randi() % Trees.SPECIES.size())
	w.add_drop("materials:copper_bar", _mid(Vector3i(x + 2 * side, FEET, 24)), 2)
	var block := Mat.index(Items.get_item(_items_with("place")[0]).place)
	for y in [FEET, FEET + 1]:
		w.set_cell(x + 5 * side, y, 24, block)
		spots.append(Vector3i(x + 5 * side, y, 24))
	w.crack(Vector3i(x + 5 * side, FEET, 24), block)


## A book or a note by player `by`, a collectible card of some grade ("" for another item).
func _text_of(id: String, by: int) -> String:
	if CardThings.is_card(id):
		return CardThings.text_of(_one(["core:bear", "core:oasis"]), rng.randi_range(0, 4))
	if Books.is_book(id):
		return Books.make(id, "", by, "Author", "Book", "Words", "")
	return Notes.make(id, by, "Author", "Words") if Notes.is_note(id) else ""


## Gives `who` things of `most` kinds of CARRIED, and something into the bags among them.
func _fill(who, most: int) -> void:
	var left := Array(CARRIED.split(" "))
	for i in most:
		_give(who, _one(_items_with(left.pop_at(rng.randi() % left.size()))))
	_remember(who)
	who.give("materials:copper_bar", 5)


## Two outfits of the clothes `who` carries, and of some they do not (Protocol.OUTFIT_WEAR).
func _remember(who) -> void:
	who.outfits = []
	for i in 2:
		var gear := {}
		for id: String in who.inventory.stacks().map(func(s: Array) -> String: return s[0]) + [_one(_items_with("wear_on"))]:
			var on := str(Items.get_item(id).get("wear_on", ""))
			if Outfits.slots().has(on) and rng.randf() < 0.7:
				gear[on] = [id, ""]
		who.outfits.append({"name": "", "pic": "snow", "gear": gear})


## Gives `who` a few of `id`: a tool worn, a book or a note written, a bag with something in it (a bottle for the sea with
## a note).
func _give(who, id: String) -> void:
	var rec := Items.get_item(id)
	who.give(id, mini(rng.randi_range(1, 6), int(rec.stack)), int(rec.get("durability", 0)) / 3, Inventory.NORMAL, _text_of(id, who.id))
	for i in who.inventory.slots.size():
		var slot = who.inventory.slots[i]
		var bag = who.inventory.open(i) if slot != null and slot[0] == rec.id else null
		if bag != null:
			if bag.is_empty():
				var inside: String = _items_with("note.here")[0] if rec.get("casts_to", "") != "" else _one(Array(Items.IDS))
				bag.add(inside, 1, 0, null, Inventory.NORMAL, _text_of(inside, who.id))
			who.inventory.close(i, bag)


## Puts a backpack on the thief and fills with `how` 1 the slots they always have, the backpack's left free, with 2 every
## slot (0: nothing): what has nowhere to go must stay where it was (Inventory.wear).
func _stuff(how: int) -> void:
	if how == 0:
		return
	var inv: Inventory = a.inventory
	inv.put_on([_items_with("bag_slots")[0], 1])
	inv.put_on([_items_with("quiver_slots")[0], 1])
	for i in inv.base if how == 1 else inv.slots.size():
		if inv.slots[i] == null:
			var id: String = _one(Array(Items.IDS))
			inv.slots[i] = Inventory.stack(id, rng.randi_range(1, Items.stack_size(id)), 0, null, Inventory.NORMAL, _text_of(id, THIEF))


## What the others do meanwhile: the friend and the neighbour work, the friend plays, offers to trade and to duel; the thief
## stands somewhere else, now and then dead or in another team, with the things for some recipe. What the server tells
## everyone then is read.
func _life() -> void:
	if a.is_dead():
		a.revive(_mid(Vector3i(14, FEET, 16)))
	a.sleep(false)
	a.album.add_parts(_one(["core:bear", "core:oasis"]), 5, 0)
	a.album.add_wild()
	a.vitals.health = 100.0
	a.vitals.stamina = 100.0
	var at: Vector3i = _one([Vector3i(14, FEET, 16), Vector3i(14, FEET, 7), Vector3i(20, FEET, 12), Vector3i(15, FEET, 24), Vector3i(18, FEET, 27),
		Vector3i(21, FEET, 25), Vector3i(9, FEET, 27), Vector3i(6, FEET, 9), Vector3i(13, FEET, 29)])
	if not s.peace.spots.is_empty():
		at = _one(BY_START)
	_put_at(a, at)
	_put_at(friend.who, at + Vector3i(1, 0, 1))
	var now: float = thief.requests._now()
	for l: PlayerLink in [friend, owner]:
		s.crews.worked(l.who, _one(s.crews.KINDS), l.who.position, 5.0, now, s.players)
	friend.who.hands = [_items_with("instrument.kind")[0], ""]
	friend.who.give(friend.who.hands[0], 1)
	s.music.play(friend.who, 0, now)
	match rng.randi_range(0, 9):
		0:
			s.trades.ask(friend.who, a, now)
		1, 2:
			s.trades.answer(friend.who, a, THIEF, true, now)
			s.trades.put(friend.who, 0, 1)
			s.trades.ready(friend.who, true, s.players)
		3:
			s.duels.ask(friend.who, a, now)
		4:
			s.duels.declined.clear()
			s.trades.declined.clear()
		5, 6:
			a.hands = friend.who.hands
			a.give(a.hands[0], 1)
			s.music.play(a, 0, now)
		8:
			s.teams.leave(THIEF)
			s.teams.invite(FRIEND, "Friend", THIEF, now)
		9:
			if rng.randf() < 0.5:
				a.die()
	recipe = _one(Crafting.BY_ID.keys())
	for id: String in Crafting.BY_ID[recipe].needs:
		a.inventory.add(id, 3 * int(Crafting.BY_ID[recipe].needs[id]))
	s.tick(0.05)
	for l in links:
		var told := l.flush()
		_look_from_the_dark()
		for bytes: PackedByteArray in told:
			var e := Protocol.decode(bytes)
			if e.is_empty():
				_note("the server says what cannot be read", "")
			elif l == away and e[0] != Protocol.YOU and _place_in(e[1]):
				_note("%s tells a stranger far off of a place here" % e[0], str(e).left(400))
			elif l == dark and not e[0] in NAMING:
				for other: PlayerLink in [thief, owner, friend, mate]:
					if not known.has(other) and _names(e[1], other.who):
						_note("%s says who is in the dark" % e[0], str(_naming(e[1], other.who)).left(400))


func _leave() -> void:
	for l in links:
		l.leave()
	links.clear()
	if s != null:
		s.close()
	s = null
	w = null
	a = null
	b = null
	thief = null
	owner = null
	friend = null
	mate = null
	away = null
	dark = null
	known.clear()


## Those the one near sees by name now are known to them (`known`) in this yard: in the light, or by day.
func _look_from_the_dark() -> void:
	for l: PlayerLink in [thief, owner, friend, mate]:
		if not known.has(l) and s.sight.sees(dark.who, l.who, Sight.HIDDEN, Time.get_ticks_msec() / 1000.0) == Sight.NAMED:
			known[l] = true


## Whether `v`, an event's arguments, names a place here: anything but the player's far off own.
static func _place_in(v: Variant) -> bool:
	if v is Vector3i or v is Vector2i:
		return v.x < FAR.x / 2
	if v is Vector3:
		return v.x < FAR.x / 2 * WorldData.CELL
	if v is Dictionary:
		return v.keys().any(_place_in) or v.values().any(_place_in)
	return v is Array and v.any(_place_in)


## Whether `v`, an event's arguments, names player `p`, by their number or their name.
static func _names(v: Variant, p) -> bool:
	if v is int:
		return v == p.id
	if v is String:
		return v.contains(p.player_name)
	if v is Dictionary:
		return v.keys().any(_names.bind(p)) or v.values().any(_names.bind(p))
	return v is Array and v.any(_names.bind(p))


## The innermost part of `v` that names player `p` (_names): one record of a long list.
static func _naming(v: Variant, p) -> Variant:
	for part: Variant in v.values() if v is Dictionary else v if v is Array else []:
		if (part is Array or part is Dictionary) and _names(part, p):
			return _naming(part, p)
	return v


# --- What must not change -----------------------------------------------------------

## All that is the neighbour's, name -> what it is like (the name's part before " at " says what it is): their land as it
## is saved (blocks, plants, beds), the things (but not what is in a box open to all, nor a
## game played on a board), ghosts and boats on it, the claim and
## its rights, and the neighbour and their mate themselves.
func _theirs() -> Dictionary:
	var out := {}
	for key in [Vector2i(1, 0), Vector2i(1, 1)]:
		var chunk := w.pack_chunk(key)
		# What lies on the ground is whoever's picks it up.
		chunk.erase("drops")
		chunk.cracks = w.cracks.get(key, {}).duplicate()
		for part: String in chunk:
			# A packed array is the world's own, not a copy.
			var kept: Variant = chunk[part]
			out["land: %s at %s" % [part, key]] = kept.duplicate() if typeof(kept) >= TYPE_PACKED_BYTE_ARRAY else kept
	for e: Dictionary in s.placed.things + s.placed.lights:
		if _there(e.cell) or not Placed.is_light(e) and s.placed.cells_of(e).any(_there):
			var thing := Placed.record(e)
			if Items.get_item(e.item).get("open_to_all", false):
				thing.erase("items")
			# Anyone may sit down to a game on anyone's board (BoardGames; the rules of it: board_games_test).
			thing.erase("parties")
			out["thing: %s at %s" % [e.item, e.cell]] = thing
	for c: Vector3i in s.plans.cells:
		if _there(c):
			out["ghost of a block at %s" % c] = s.plans.cells[c]
	for t: Dictionary in s.plans.things:
		if t.cells.any(_there):
			out["ghost of a thing at %s" % t.cell] = t.duplicate(true)
	for v: Dictionary in s.actions.vessels.list.values():
		if v.at.x >= BORDER * WorldData.CELL:
			var boat := v.duplicate()
			boat.items = v.items.to_dict() if v.get("items") != null else null
			out["boat at %s" % v.id] = boat
	for claim: Dictionary in s.territory.claims.values():
		if claim.by == OWNER:
			out["claim"] = claim.duplicate(true)
	out["claim: rights"] = [s.territory.rights_of(OWNER), s.territory.color_of(OWNER)]
	out["claim: squares"] = range(BORDER / 2 * SIZE / 2).map(func(i: int) -> Variant:
		return s.territory.squares.get(Vector2i(BORDER / 2 + i % (BORDER / 2), i / (BORDER / 2))))
	if not s.peace.spots.is_empty():
		_of_the_start(out)
	out["team"] = s.teams.view(OWNER)
	for l: PlayerLink in [owner, mate]:
		var who = l.who
		var saved: Dictionary = who.to_dict()
		for part: String in saved:
			out["%s: %s" % [who.player_name, part]] = saved[part]
		out["%s: body" % who.player_name] = [who.position, who.vitals.health, who.vitals.stamina, who.vitals.satiety, who.riding, who.seat]
		out["%s: work" % who.player_name] = l.workshop.queue.jobs.size()
	return out


## Puts into `out` what nobody may change by the start of the world: its camp (but not what its chest holds), and the
## ground, the blocks, the ghosts and the players' things on the cells `kept` (but the station _station stands there).
func _of_the_start(out: Dictionary) -> void:
	for e: Dictionary in s.placed.camp_things(s.peace.spots[0]):
		var thing := Placed.record(e)
		thing.erase("items")
		out["camp: %s at %s" % [e.item, e.cell]] = thing
	var ground := PackedInt32Array()
	for c in kept:
		ground.append(w.get_cell(c.x, c.y, c.z))
	out["start: ground"] = ground
	for c: Vector3i in s.plans.cells:
		if c in kept:
			out["start: ghost at %s" % c] = s.plans.cells[c]
	for e: Dictionary in s.placed.things + s.placed.lights:
		if e.has("by") and e.cell != STATION and e.cell in kept:
			out["start: thing at %s" % e.cell] = e.item


## Whether cell `c` is in the neighbour's claim (their post stands on FEET).
func _there(c: Vector3i) -> bool:
	return c.x >= BORDER and c.x < SIZE and c.z >= 0 and c.z < SIZE and absi(c.y - FEET) <= s.territory._levels()


## What is new, gone or other in `now` than in `was`: its name -> the name without the place, and of a record with names in
## it which of them.
static func _changed(was: Dictionary, now: Dictionary) -> Dictionary:
	var out := {}
	for name: String in now:
		if not was.has(name) or was[name] != now[name]:
			out[name] = name.get_slice(" at ", 0)
			var record: Variant = now[name]
			if was.get(name) is Dictionary and record is Dictionary and not record.is_empty() and record.keys()[0] is String:
				var parts := _changed(was[name], record).keys()
				parts.sort()
				out[name] += ": " + ", ".join(parts)
	for name: String in was:
		if not now.has(name):
			out[name] = name.get_slice(" at ", 0) + (" gone" if name.contains(" at ") else "")
	return out


## How many of each item there are in the world: carried, worn, being worked, standing, lying, in chests, bags and boats.
func _census() -> Dictionary:
	var out := {}
	for l in links:
		_count_bag(out, l.who.inventory)
		for job: Dictionary in l.workshop.queue.jobs:
			for t: Array in job.get("took", []):
				_count(out, t[0], t[1])
	for e: Dictionary in s.placed.things + s.placed.lights:
		_count(out, e.item, 1)
		_count(out, e.get("wreath", ""), 1)
		_count(out, e.get("shutters", {}).get("id", ""), 1)
		for id: String in e.get("top", []) + e.get("stuck", []):
			# (A case's line has the insect's size and finder after its id.)
			_count(out, Specimens.parted(id)[0], 1)
		_count(out, Placed.trophy_of(e).get("fish", ""), 1)
		_count(out, written, e.get("books", []).size())
		_count(out, note_written, e.get("notes", []).size() - e.get("notes", []).count(""))
		_count_bag(out, e.get("items"))
		if e.has("zip") and (ZipLine.tip(e) < ZipLine.tip(e) + e.zip or s.zips.other_end(e).is_empty()):
			_count(out, _items_with("zip")[0], 1)
	for shot: Array in s.actions._rope_shots:
		_count(out, shot[2], 1)
	for v: Dictionary in s.actions.vessels.list.values():
		_count(out, v.item, 1)
		_count_bag(out, v.get("items"))
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == Items.SACK:
				d[3].map(_count_slot.bind(out))
			else:
				_count(out, d[0], WorldActions.count(d))
	return out


## Counts `n` of `id` as what it goes back into the bag as: a rug on a wall is a rug, a wilted vase its pot.
func _count(out: Dictionary, id: String, n: int) -> void:
	if id == "" or n <= 0:
		return
	if not counted_as.has(id):
		counted_as[id] = Placed.taken_down_as(Placed.taken_as(id))
	id = counted_as[id]
	out[id] = out.get(id, 0) + n


func _count_bag(out: Dictionary, bag) -> void:
	if bag == null:
		return
	bag.slots.map(_count_slot.bind(out))
	if bag.quiver != null:
		bag.quiver.slots.map(_count_slot.bind(out))
	for on: String in bag.gear:
		_count(out, bag.gear[on], 1)
	for work: Dictionary in bag.works.values():
		_count_work(work, out)


## Counts what went into a station's work besides what lies in its slot: it comes back with it (Inventory.take_work).
func _count_work(work: Dictionary, out: Dictionary) -> void:
	for t: Array in work.get("with", []):
		_count(out, t[0], t[1])


## Counts slot array `x` (null: an empty one) and what the bag in it holds.
func _count_slot(x: Variant, out: Dictionary) -> void:
	if x == null:
		return
	_count(out, x[0], x[1])
	if x.size() > 3 and x[3] is Dictionary:
		for inside: Variant in x[3].get("slots", []):
			_count_slot(inside, out)
		for work: Dictionary in x[3].get("works", []).map(Inventory._work_in):
			_count_work(work, out)
