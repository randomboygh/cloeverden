extends RefCounted
## One player on the server (plan/architecture/server.md): their character (Player)
## and workshop in the session, their requests (Requests), and the events that go back
## to the client's copies: of the player's own state (Protocol.YOU, VITALS, KNOWLEDGE,
## SKILLS, SHOP, SAY, MADE, DROPS, TELEPORT, KNOCK, PUSH, LINE, FLOW; HEARD, the chat; NOTED, the server's notices to a host; TEAM and INVITES, the
## team, MATES, where its members are; TRADE, a trade with another player; DUEL, a duel; ROSTER, every player in the world; CLAIMS, SQUARES and LAND, the territory), of the things placed (PROPS, PROP,
## PROP_GONE, PROP_LIT, PROP_OPENED, PROP_FUEL, PROP_WATER, PROP_MELT, CHEST; RANG, a bell heard, BALL, a ball kicked; METEOR, a stone from the sky; LANTERN_FLEW, a sky lantern let go; WHALE, one near), of the blueprint (PLANS, PLAN_CELLS, GHOST_THING, GHOST_THING_GONE), of the rafts and boats
## (VESSELS, VESSEL, VESSEL_GONE), of the clock (CLOCK, PHENOMENA) and of the animals (ANIMAL,
## ANIMAL_GONE, SNAP, STEP, TAME). What changed is noted from the rules' signals and sent
## once per flush: after a request, so the client sees the state before the reply, and
## after each tick. Over a socket (send_world) the link also brings the client its copy
## of the world (С3.2): the chunks made within Session.ZONE of the body (farther for a larger screen, Session.reach_for), nearest first
## (CHUNK, a few a flush; FORGET beyond Session.DROP; a chunk whose looks changed is sent
## again), the cells changed in the chunks it holds (CELLS), the things on the ground
## with their list (DROPS) and what was taken (TAKEN); over the loop the client reads
## the one world itself. A client learns no more than its screen shows (queue 2э): what stands,
## burns, swims, is planned or carried out of the chunks it holds is told with its chunk
## (_near_events), a thing there only as the map marks it (Placed.far_record), an animal
## once it comes near (_snap). The methods are connected, not lambdas, so the link is freed
## with the session; what is connected to the session's own objects is disconnected on
## leave.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Player := preload("res://src/server/player.gd")
const Requests := preload("res://src/server/requests.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Session := preload("res://src/shared/game/session.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const Kites := preload("res://src/shared/game/hands/kites.gd")
const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const KnownLand := preload("res://src/server/known_land.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const BeastWays := preload("res://src/shared/game/beasts/beast_ways.gd")
const Sight := preload("res://src/shared/game/player/sight.gd")

## Chunks sent in one flush at most (each a few KB zstd).
const CHUNKS_PER_FLUSH := 2
## On joining the things placed go nearest first in pieces of PROPS_PIECE things,
## PROPS_PIECES a flush at most, from the world's stream room: a big base never makes
## one frame too big to send, nor one flush too long to build (2026-12-03 audit NET-101).
const PROPS_PIECE := 128
const PROPS_PIECES := 2
## Things told in full in one flush at most once their chunk is sent (_near_events): the client puts them into its world
## in one frame, some 60 us each on a PC, 4-5 times that on a phone. One that stores, a light and a ghost thing take as
## long as FULL_HEAVY of them, FULL_GHOSTS ghost cells as long as one; the cells go PLAN_PIECE at a time. Behind the
## loading screen, as the player joins, more.
const FULL_MOST := 32
const FULL_JOINING := 512
const FULL_HEAVY := 4
const FULL_GHOSTS := 4
const PLAN_PIECE := 64
## Chunks past the zone an animal the client knows is let go of (ANIMAL_GONE), so one on the edge does not come and go.
const BEAST_LEFT := 2
## Rings of this many cells round the body by which the things are put in order.
const PROPS_RING := 16
const PROPS_RINGS := 64

## The points of the skills, growing with each swing, are told no more often than this
## (seconds), and at once when a level rose.
const SKILLS_EVERY := 1.0
## How often what acts on the body is looked at for a change (Protocol.EFFECTS), seconds.
const EFFECTS_EVERY := 1.0
## Seconds between the minds of the animals near (Protocol.MINDS) while the player asked
## for them, and how far round the body they are told (world units).
const MINDS_EVERY := 0.25
const MINDS_REACH := 30.0
var session
var who: Player
var workshop: Workshop
var requests: Requests
## Events encoded, waiting for the next flush.
var outbox: Array[PackedByteArray] = []
## Seconds between the clock's snapshots (CLOCK); the client runs the time between them.
const CLOCK_EVERY := 0.25
## Seconds between the animals' snapshots (SNAP): 0 sends one every flush (the loop);
## over a socket the server sets a few a second.
var snap_every := 0.0
var _snap_sent := -1.0
## Seconds between the other players' snapshots (PEOPLE); 0 every flush.
var people_every := 0.0
var _people_sent := -1.0
## The last PEOPLE entry sent of each other player, by id: those the player sees now.
var _people := {}
## Who each of them is, as last told (PERSON), and what they are to the player's eye (Sight.sees), by id.
var _persons := {}
var _seen := {}
## The number each other player seen or heard is told under, by id (_number), and the last one made up.
var _numbers := {}
var _alias := ALIAS
## The numbers made up for those the player does not know by name start here, over any player's own.
const ALIAS := 1 << 30
## Of each player seen, by id: the count of the work their hands had done when they came into sight, -1 for one still
## going, and what is added to the count (_work_of).
var _works := {}
## Seconds a work goes on being one just begun: the figure of one coming into sight does it.
const WORK_FRESH := 1.0
## Where each player heard but not seen was last told to play, by id (MUSIC_AT), by steps of HEARD_STEP world units: an
## ear tells no better; and when their last live note was told.
var _heard_at := {}
var _noted := {}
const HEARD_STEP := 3.0
## Seconds after a live note its player keeps the number it was told under: longer than a key held sounds
## (Instruments.MOST_HOLD), so its letting go finds it.
const NOTE_LASTS := 15.0
## Seconds between the teammates' columns on the map (MATES); 0 every flush. The list
## last sent, null when it is to be sent whatever it holds (joining).
var mates_every := 0.0
var _mates_sent := -1.0
var _mates: Variant = null
var _sleepers: Array = []
## The list of every player last sent (ROSTER, checked with MATES), null to send it again.
var _roster: Variant = null
## The teammates' markers shown to the team last sent (TEAM_MARKS, checked with MATES), null
## to send them again.
var _team_marks: Variant = null
## The client gets its copy of the world from here (a socket); false over the loop.
var send_world := false
## The chunks the client holds (sent and not forgotten), and those to send again.
var _sent := {}
var _again := {}
## Cells changed since the last flush, and the chunks whose things on the ground changed.
var _cells := {}
var _drops := {}
## The chunks sent since the last _near_events, whose things, blueprint and fires go after them.
var _came: Array[Vector2i] = []
## The things placed the client knows of, over a socket: chunk key -> {_name_of -> true when told in full (Placed.record)
## and not changed since, false when told from afar or changed out of the client's chunks}: with the chunk it is told
## again (2026-12-03 audit NET-106). A stranger's thing is told of only with its chunk; left behind, it stays in the
## client's copy, so on its map, as it was seen last, and that it is gone is told when the chunk comes again.
var _known := {}
## The things of the player's own and their team's out of the client's chunks that came into the world or left it since
## the last flush, by _name_of -> what the client knows of it (Placed.far_record; null: nothing yet, {}: something else).
## One changed in what is not told from afar (a book taken off a shelf is a shelf set down anew) is not told of at all
## (_far_events).
var _far_was := {}
## The things of the chunks sent still to be told in full (null: one taken out of the world meanwhile), the pieces
## of the blueprint there (_queue_plan) and, after what is of a chunk, its key; and the next.
var _full_left: Array = []
var _full_next := 0
## The chunks whose things are all told by now, for the next flush to say so (Protocol.SEEN): by then their land is
## told too (_land_events comes first in it).
var _whole: Array = []
## Joining: the chunks of the zone and what stands in them are still on their way for the first time.
var _joining := true
## Over a socket: the vessels the client knows of, id -> [where it was told each is (world units), whether it is told
## wherever it goes, _our_boat]. A stranger's left behind stays on the map there till its chunk comes again.
var _boats := {}
## The vessels whose cargo changed since the client was told of it, by id, and whether one of them may have come near.
var _cargo := {}
var _cargo_look := false
## The land count (LAND) is looked at again when claims, squares, teams or skills change,
## else every LAND_EVERY seconds, not on every flush (audit NET-107: `used` goes over
## every claim).
const LAND_EVERY := 1.0
var _land_due := true
var _land_sent := -1.0
## What the last look round the zone (_world_events) covered: the homes, the reach and
## whether every chunk there was sent. While they stay so the rings are not walked again
## (audit NET-107).
var _zone := []
var _zone_full := false
## Grass cells cut short since the last flush (ActionsGather.grass_changed).
var _grass := {}
## The forest fire's columns changed since the last flush (ActionsNature.fire_changed): col
## -> [kind, level, struck], empty when it went out; filled with all of them on joining.
var _fires := {}
## The holes in the ice changed since they were last sent (Ice.changed), or the chunks the client holds did; the
## holes last told over a socket: those in its chunks.
var _holes := true
## What of the drawings the client is not told yet: chunk -> {face: true}, or null for all of the chunk's (Drawings).
var _sketched := {}
var _holes_told: Array = []
## Chunks whose cracked cells changed since the last flush (Decay.cracks_changed).
var _cracks := {}

var _you := true
var _bag := true
## The parts of the state YOU last told ("state", "home", "respawns").
var _told := {}
var _team := true
var _invites := true
## The player's trade or askings to trade changed (Trades.changed): a TRADE is due.
var _trade := true
## The player's duel or challenges changed (Duels.changed): a DUEL is due.
var _duel := true
## Who carries the player or whom they carry changed, or an asking (Carries.changed): a CARRY is due.
var _carry := true
## The end of a rope the player tied, or their ride along a zip line, changed (Zips.changed): a ZIP is due.
var _zip := true
## How many of the player's animals die of hunger soon, as they were last told (Protocol.STARVING).
var _starving := 0
## The player was thanked for what they built, or thanked (Thanks.changed): a THANKS is due.
var _thanks := true
## The list of what the player's team needs changed (Errands.changed): an ERRANDS is due.
var _errands := true
## The names of the land to tell ([kind, cell] each, PlaceNames.changed), all of them at first; what the player is at is due
## (PlaceNames.moved), and whether they were told they may take names off.
var _names: Array = []
var _names_all := true
var _place_here := true
var _hosts := false
## The animal the player rides, or its strength, changed (Riding.changed): a RIDE is due.
var _ride := true
## The tame animals whose saddlebags are to be told of (Protocol.PACK), and those whose were, by id.
var _packs := {}
var _pack_told := {}
## The claims are told again (made, gone, a team changed); squares changed since the last
## flush (all of them when `_squares_all`); the land told last ([used, budget]).
var _claims := true
var _squares_all := true
var _squares: Array = []
## The numbers of those whose things, boats and land the client is told of wherever they are (_look_whose): the player and
## their team.
var _whose := {}
## Over a socket: what the client knows of the land, and the claims last told (null: none yet).
var _known_land: KnownLand
var _claims_told: Variant = null
var _land: Array = []
var _fight: Array = []
## The group work last told (Protocol.CREW).
var _crew: Array = []
## The fishing line last told (Protocol.LINE).
var _line: Array = [Vector3.INF, false, 1]
## Whether the player's kite was last told up (Protocol.KITE_FLOWN).
var _kite := false
var _flow := Vector2.ZERO
## How much the current where the player is changes before it is told again (cells a
## second).
const FLOW_TOLD := 0.05
var _shop := true
var _knowledge := true
## The knowledge as last told (Knowledge.to_dict): only the parts that changed go again.
var _knows := {}
## The rare phenomena that run are to be told (Protocol.PHENOMENA).
var _phenomena := true
## The player's album since told (Protocol.ALBUM): whether all of it is due, the cards that changed ("" the parts that fit
## any), what the deeds brought ({card: parts}).
var _album_all := true
var _album := {}
var _album_came := {}
## The finds since told (Protocol.FINDS): item id -> [the largest size, whether its card is new].
var _finds := {}
## The player's melodies changed since told (Protocol.MELODIES), and the melodies within
## Music.HEARD as last told: {player id: the session seconds it started}.
var _melodies := true
var _heard := {}
## The skills: changed since told (`_skills`), a level rose (`_skills_now`), when last told.
var _skills := true
var _skills_now := false
var _skills_sent := -1.0
var _vitals: Array = []
## What acts on the body as last told (Protocol.EFFECTS), and when it was last looked at.
var _effects: Array = []
var _effects_seen := -1.0
## The undo and redo counts the client was last told (Protocol.PLAN_HISTORY).
var _history := [0, 0]
## On joining, every thing placed and every animal there is goes in one flush.
var _all := true
## The things placed still to be told since joining, nearest first (null: one taken out of the world meanwhile; [thing]:
## one the client knows, to be told anew as its team's, _on_team), the next of them, and whether the next piece is the
## first (Protocol.PROPS: it clears the client's copy). Over a socket the last `_props_zone` of them stand within the
## zone: they wait for it to be sent whole, as each comes in full with its chunk (_near_events).
var _props_left: Array = []
var _props_next := 0
var _props_first := false
var _props_zone := 0
var _clock_sent := -1.0
var _minds_sent := -1.0
## The last SNAP entry sent of each animal, by its id: one that did not move is not sent again.
var _snapped := {}
## The next snapshot looks at every animal (on joining), else at those that stepped and
## those born since the last one (see _snap).
var _snap_all := true
var _born := []
## The animals left out of a snapshot for being beyond the player's zone (_far), by id: told
## when they come within it, even standing still.
var _far_ones := {}
## The animals whose TAME is due, by id: told when within the player's zone, looked at every TAMES_EVERY
## seconds.
const TAMES_EVERY := 0.25
var _tames := {}
## How near its owner (cells) a tame animal gives away where they are (_with_unknown), and whether somebody went out of
## the player's sight since the last SNAP: the animals that go with them do too.
const BESIDE := 16.0
var _lost_sight := false
var _tames_sent := -1.0
## Over a socket: the animals the client knows of (ANIMAL), by id, and the chunk the body was in at the last snapshot.
var _beasts := {}
var _snap_home := Vector2i.ZERO
## The trails the player reads (_trail_events): how many points of a beast's way (BeastWay) their skill shows, and the
## beasts whose way is to be told, by id: [the beast, the number of the first point another than they were told]; told
## once within the player's zone, looked at every TRAILS_EVERY seconds.
const TRAILS_EVERY := 0.25
var _trail_points := 0
var _trails := {}
var _trails_sent := -1.0
## The bytes the world's stream may still take in this flush (flush's `room`, -1 no limit).
var _room := -1


func _init(s) -> void:
	session = s
	who = Player.new()
	workshop = Workshop.new(who, session.placed, session.rules)
	who.tool_used.connect(workshop.use_tool)
	requests = Requests.new(session, who, workshop)
	_known_land = KnownLand.new(session.territory, _whose, _sent)
	requests.told = player_told
	session.add_player(who, workshop)
	# The server's body walks the world when the client's claims are checked (3А).
	who.body.world = session.world
	who.body.clock = session.clock
	who.body.whales = session.whales.courses
	who.inventory.changed.connect(_mark_bag)
	who.state_changed.connect(_mark_you)
	workshop.knowledge.learned.connect(_on_learned)
	workshop.knowledge.noted.connect(_on_noted)
	workshop.knowledge.find.connect(_on_find)
	who.album.changed.connect(_on_album)
	who.album.reread.connect(_on_album_reread)
	session.deeds.paid.connect(_on_card_paid)
	who.skills.changed.connect(_on_skills)
	who.skills.leveled.connect(_on_leveled)
	workshop.changed.connect(_mark_shop)
	workshop.made.connect(_on_made)
	workshop.left.connect(_on_made)
	who.said.connect(_on_said)
	who.laid.connect(_on_laid)
	who.moved.connect(_on_moved)
	who.knocked.connect(_on_knocked)
	var placed = session.placed
	placed.added.connect(_on_placed)
	placed.removed.connect(_on_removed)
	placed.lit_changed.connect(_on_lit)
	placed.fuel_changed.connect(_on_fuel)
	placed.water_changed.connect(_on_water)
	placed.melt_changed.connect(_on_melt)
	placed.opened.connect(_on_opened)
	placed.rang.connect(_on_rang)
	session.guards.blocked.connect(_on_blocked)
	session.fights.struck.connect(_on_struck_by_hand)
	session.wildlife.mauled.connect(_on_mauled)
	session.wildlife.howled.connect(_on_howled)
	session.companions.warned.connect(_on_warned)
	session.wildlife.spitted.connect(_on_spitted)
	session.wildlife.nipped.connect(_on_nipped)
	session.meteorites.flew.connect(_on_meteor)
	session.whales.swims.connect(_on_whale)
	session.lantern_flew.connect(_on_lantern)
	placed.kicked.connect(_on_kicked)
	session.music.saved.connect(_on_melody_saved)
	session.music.noted.connect(_on_music_note)
	session.crews.helped.connect(_on_helped)
	for e: Dictionary in placed.things:
		_watch_chest(e)
	session.plans.changed.connect(_on_plan)
	session.plans.thing_changed.connect(_on_plan_thing)
	var wild = session.wildlife
	wild.born.connect(_on_born)
	wild.gone.connect(_on_gone)
	wild.stepped.connect(_on_stepped)
	session.ways.changed.connect(_mark_trail)
	wild.limped.connect(_on_limped)
	session.yard.changed.connect(_on_tame)
	var actions = session.actions
	actions.cell_changed.connect(_on_cell)
	actions.cells_set.connect(_on_cells)
	placed.cell_changed.connect(_on_cell)
	actions.drops_changed.connect(_on_drops)
	session.ice.changed.connect(_on_holes)
	session.drawings.changed.connect(_on_sketched)
	session.decay.cracks_changed.connect(_on_cracks)
	session.decay.crumbled.connect(_on_crumbled)
	actions.looks_changed.connect(_on_looks)
	actions.chunk_changed.connect(_on_looks)
	actions.grass_changed.connect(_on_grass)
	actions.fire_changed.connect(_on_fire)
	actions.struck.connect(_on_struck)
	actions.spores.connect(_on_spores)
	actions.taken.connect(_on_taken)
	actions.vessels.changed.connect(_on_vessel)
	actions.vessels.gone.connect(_on_vessel_gone)
	actions.vessels.loaded.connect(_on_vessel_cargo)
	session.teams.changed.connect(_on_team)
	session.teams.invited.connect(_on_invited)
	session.trades.changed.connect(_on_trade)
	session.duels.changed.connect(_on_duel)
	session.duels.ended.connect(_on_duel_ended)
	session.duels.over.connect(_on_duel_over)
	session.carries.changed.connect(_on_carry)
	session.zips.changed.connect(_on_zip)
	session.thanks.changed.connect(_on_thanks)
	session.errands.changed.connect(_on_errands)
	session.place_names.changed.connect(_on_place_names)
	session.place_names.moved.connect(_on_place_moved)
	session.riding.changed.connect(_on_ride)
	session.riding.packed.connect(_on_tame)
	session.teams.near_changed.connect(_on_near_changed)
	session.teams.called.connect(_on_called)
	session.teams.map_passed.connect(_on_map_passed)
	session.territory.claims_changed.connect(_on_claims)
	session.territory.squares_changed.connect(_on_squares)
	session.clock.calendar.changed.connect(_on_phenomena)


## Takes the player out of the session, and the link off the session's signals.
func leave() -> void:
	session.teams.gone(who.id, Time.get_unix_time_from_system())
	session.remove_player(who)
	var placed = session.placed
	placed.added.disconnect(_on_placed)
	placed.removed.disconnect(_on_removed)
	placed.lit_changed.disconnect(_on_lit)
	placed.fuel_changed.disconnect(_on_fuel)
	placed.water_changed.disconnect(_on_water)
	placed.melt_changed.disconnect(_on_melt)
	placed.opened.disconnect(_on_opened)
	placed.rang.disconnect(_on_rang)
	session.guards.blocked.disconnect(_on_blocked)
	session.fights.struck.disconnect(_on_struck_by_hand)
	session.wildlife.mauled.disconnect(_on_mauled)
	session.wildlife.howled.disconnect(_on_howled)
	session.companions.warned.disconnect(_on_warned)
	session.wildlife.spitted.disconnect(_on_spitted)
	session.wildlife.nipped.disconnect(_on_nipped)
	session.meteorites.flew.disconnect(_on_meteor)
	session.whales.swims.disconnect(_on_whale)
	session.lantern_flew.disconnect(_on_lantern)
	placed.kicked.disconnect(_on_kicked)
	session.music.saved.disconnect(_on_melody_saved)
	session.music.noted.disconnect(_on_music_note)
	session.crews.helped.disconnect(_on_helped)
	session.deeds.paid.disconnect(_on_card_paid)
	placed.cell_changed.disconnect(_on_cell)
	var actions = session.actions
	actions.cell_changed.disconnect(_on_cell)
	actions.cells_set.disconnect(_on_cells)
	actions.drops_changed.disconnect(_on_drops)
	session.ice.changed.disconnect(_on_holes)
	session.drawings.changed.disconnect(_on_sketched)
	session.decay.cracks_changed.disconnect(_on_cracks)
	session.decay.crumbled.disconnect(_on_crumbled)
	actions.looks_changed.disconnect(_on_looks)
	actions.chunk_changed.disconnect(_on_looks)
	actions.grass_changed.disconnect(_on_grass)
	actions.fire_changed.disconnect(_on_fire)
	actions.struck.disconnect(_on_struck)
	actions.spores.disconnect(_on_spores)
	actions.taken.disconnect(_on_taken)
	actions.vessels.changed.disconnect(_on_vessel)
	actions.vessels.gone.disconnect(_on_vessel_gone)
	actions.vessels.loaded.disconnect(_on_vessel_cargo)
	session.teams.changed.disconnect(_on_team)
	session.teams.invited.disconnect(_on_invited)
	session.trades.changed.disconnect(_on_trade)
	session.duels.changed.disconnect(_on_duel)
	session.duels.ended.disconnect(_on_duel_ended)
	session.duels.over.disconnect(_on_duel_over)
	session.carries.changed.disconnect(_on_carry)
	session.zips.changed.disconnect(_on_zip)
	session.thanks.changed.disconnect(_on_thanks)
	session.errands.changed.disconnect(_on_errands)
	session.place_names.changed.disconnect(_on_place_names)
	session.place_names.moved.disconnect(_on_place_moved)
	session.riding.changed.disconnect(_on_ride)
	session.riding.packed.disconnect(_on_tame)
	session.teams.near_changed.disconnect(_on_near_changed)
	session.teams.called.disconnect(_on_called)
	session.teams.map_passed.disconnect(_on_map_passed)
	session.territory.claims_changed.disconnect(_on_claims)
	session.territory.squares_changed.disconnect(_on_squares)
	session.clock.calendar.changed.disconnect(_on_phenomena)
	session.plans.changed.disconnect(_on_plan)
	session.plans.thing_changed.disconnect(_on_plan_thing)
	for e: Dictionary in placed.things:
		if e.items != null and e.items.changed.is_connected(_chest_call(e)):
			e.items.changed.disconnect(_chest_call(e))
	var wild = session.wildlife
	wild.born.disconnect(_on_born)
	wild.gone.disconnect(_on_gone)
	wild.stepped.disconnect(_on_stepped)
	session.ways.changed.disconnect(_mark_trail)
	wild.limped.disconnect(_on_limped)
	session.yard.changed.disconnect(_on_tame)


## The player comes back on a new connection (a page reloaded): the requests count
## from one again, and the next flush brings everything, as on joining.
func rejoin() -> void:
	# Back in the game: looking, until the client says otherwise.
	Presence.back(who)
	requests.last_seq = -1
	requests.last_reply = []
	_you = true
	_bag = true
	_told.clear()
	_team = true
	_invites = true
	_trade = true
	_duel = true
	_carry = true
	_names_all = true
	_place_here = true
	_ride = true
	_pack_told.clear()
	_claims = true
	_claims_told = null
	_squares_all = true
	_squares.clear()
	_land = []
	_fight = []
	_line = [Vector3.INF, false, 1]
	_kite = false
	_flow = Vector2.ZERO
	_shop = true
	_knowledge = true
	_knows = {}
	_phenomena = true
	_melodies = true
	_album_all = true
	_heard.clear()
	_skills = true
	_skills_now = true
	_all = true
	_starving = 0
	_errands = true
	_clock_sent = -1.0
	_snap_sent = -1.0
	_people_sent = -1.0
	_people.clear()
	_persons.clear()
	_seen.clear()
	_numbers.clear()
	_works.clear()
	_heard_at.clear()
	_noted.clear()
	_mates_sent = -1.0
	_mates = null
	_sleepers = []
	_roster = null
	_team_marks = null
	_sent.clear()
	_again.clear()
	_cells.clear()
	_drops.clear()
	_came.clear()
	_known.clear()
	_far_was.clear()
	_full_left = []
	_full_next = 0
	_whole.clear()
	_joining = true
	_boats.clear()
	_cargo.clear()
	_beasts.clear()
	_land_due = true
	_zone = []
	_zone_full = false
	_grass.clear()
	_cracks.clear()
	# The client's world copy starts empty: the fires burning and the holes in the ice are told again with the chunks.
	_fires.clear()
	_holes = true
	_holes_told = []
	# What piled up while the player was away is in the full flush; sent again after
	# it, a thing placed meanwhile would be put twice.
	outbox.clear()
	# The client starts with nothing to undo: it is told the counts again.
	if _history != [0, 0]:
		_push(Protocol.PLAN_HISTORY, _history.duplicate())


## Takes message `bytes` from the client: the reply's bytes for a request, null for an
## event.
func handle(bytes: PackedByteArray) -> Variant:
	return handle_msg(Protocol.decode(bytes))


## handle for a message already decoded (Protocol.decode), as the server has it.
func handle_msg(msg: Array) -> Variant:
	if msg.size() == 3:
		var reply := Protocol.encode(requests.handle(msg))
		var h = requests.history
		var counts := [h.undos.size(), h.redos.size()]
		if counts != _history:
			_history = counts
			_push(Protocol.PLAN_HISTORY, counts)
		return reply
	if msg.size() == 2 and msg[0] is String and msg[0] == Protocol.INPUT and msg[1] is Array:
		who.take_input(msg[1])
	return null


## A line of chat the player hears: said by player `id` named `name` (0 and "" the
## server).
func hear(id: int, name: String, text: String, team := false) -> void:
	_push(Protocol.HEARD, [id, name, text, team])


## The server's mods' files changed (Server.mods_reread): the game takes what changed.
func mods_changed(digest: String, size: int, bundles: Array) -> void:
	_push(Protocol.MODS, [digest, size, bundles])


## The rules of play the server runs now (Rules.to_dict): Protocol.RULES.
func rules(d: Dictionary) -> void:
	_push(Protocol.RULES, [d])


## Whether the player may cheat here, by whose leave and the clock's own pace (Server._tell_cheats):
## Protocol.CHEATS_MAY.
func may_cheat(told: Array) -> void:
	_push(Protocol.CHEATS_MAY, told)


## The server's message of the day (Config.motd): Protocol.MOTD.
func motd(text: String) -> void:
	_push(Protocol.MOTD, [text])


## A line the server tells its host (Server._note: a player came or went, was let in or
## not): a phrase of the game put together (Lang.line).
func note(line: String) -> void:
	_push(Protocol.NOTED, [line])


## With no connection (a player lingering, a bot): the events, the animals born and the
## chunks and cells marked to tell are let go instead of piling up (audit NET-111); a
## rejoin sends it all again (rejoin clears them too).
func drop_events() -> void:
	outbox.clear()
	_born.clear()
	_again.clear()
	_cells.clear()
	_drops.clear()
	_far_was.clear()
	_grass.clear()
	_fires.clear()
	_cracks.clear()
	_squares.clear()
	_finds.clear()


## The events for the client since the last flush: the state noted as changed first,
## then what the rules told meanwhile (a teleport after a death undone, a line after
## the bag it speaks of). `room` is the bytes the world's stream may take (new chunks,
## the snapshots of the animals and of the people), -1 no limit; with none (0: after a
## request, before its reply, and a socket too full to take more) only what changed
## goes, the zone is not searched for chunks to send or forget (audit NET-3), and the
## stream goes on where it stopped once it has room (Server.flush, audit NET-1).
func flush(room := -1) -> Array[PackedByteArray]:
	_room = room
	var out: Array[PackedByteArray] = []
	if _all:
		_look_whose()
	if _you or _bag:
		# The bag goes only when it changed, the body's state only when that did
		# (2026-11-27 audit NET-12).
		var you := {"held_back": Array(who.held_back)}
		if _bag:
			you.inventory = who.inventory.to_dict()
		if _you:
			if who.is_dead():
				# Where to come back is asked of the dead only (the death screen shows it).
				who.find_respawns(session.placed, session.teams)
			# A bag changed says the state changed too (Character._on_bag_changed): then
			# only the parts that did change go, else all of them.
			var state := {"state": who.to_dict(), "home": who.home, "respawns": who.respawns}
			for k: String in state:
				if not _bag or _told.get(k) != state[k]:
					_told[k] = state[k].duplicate(true) if state[k] is Dictionary or state[k] is Array else state[k]
					you[k] = state[k]
			if _vitals_changed() or you.has("state"):
				_vitals = _vitals_now()
				you.vitals = _vitals
		_you = false
		_bag = false
		out.append(_event(Protocol.YOU, you))
	if _vitals_changed():
		_vitals = _vitals_now()
		out.append(_event(Protocol.VITALS, _vitals))
	if _team:
		_team = false
		out.append(_event(Protocol.TEAM, [team_view()]))
	if _invites:
		_invites = false
		var now := Time.get_ticks_msec() / 1000.0
		out.append(_event(Protocol.INVITES, [session.teams.invites_of(who.id, now), session.teams.sent_of(who.id, now),
			session.teams.near_only.has(who.id)]))
	if _trade:
		_trade = false
		out.append(_event(Protocol.TRADE, session.trades.view(who.id, session.players)))
	if _duel:
		_duel = false
		out.append(_event(Protocol.DUEL, session.duels.view(who.id, session.players, Time.get_ticks_msec() / 1000.0)))
	if _carry:
		_carry = false
		out.append(_event(Protocol.CARRY, session.carries.view(who.id, session.players)))
	if _zip:
		_zip = false
		out.append(_event(Protocol.ZIP, session.zips.view(who)))
	if _thanks:
		_thanks = false
		out.append(_event(Protocol.THANKS, session.thanks.view(who.id)))
	if _errands:
		_errands = false
		out.append(_event(Protocol.ERRANDS, [session.errands.view(who.id)]))
	var starving: int = session.yard.dying.get(who.id, 0)
	if starving != _starving:
		_starving = starving
		out.append(_event(Protocol.STARVING, [starving]))
	if _names_all or not _names.is_empty():
		out.append(_event(Protocol.PLACE_NAMES, [session.place_names.all_told() if _names_all else _names.map(func(e: Array) -> Array:
			return session.place_names.told(e[0], e[1])), _names_all]))
		_names_all = false
		_names.clear()
	if _place_here or _hosts != requests.may_host:
		_place_here = false
		_hosts = requests.may_host
		out.append(_event(Protocol.PLACE_HERE, [session.place_names.here_of(who), _hosts]))
	if _ride:
		_ride = false
		out.append(_event(Protocol.RIDE, session.riding.view(who.id)))
	if _claims or _squares_all or not _squares.is_empty():
		_land_events(out)
	var now_land := Time.get_ticks_msec() / 1000.0
	if _land_due or _land_sent < 0.0 or now_land - _land_sent >= LAND_EVERY:
		_land_due = false
		_land_sent = now_land
		var land: Array = session.territory.view_for(who.id)
		if land != _land:
			_land = land
			out.append(_event(Protocol.LAND, land))
	var line := [who.line, who.bite, who.line_float]
	if line != _line:
		_line = line
		out.append(_event(Protocol.LINE, _line))
	if Kites.up(who) != _kite:
		_kite = who.kite_up
		out.append(_event(Protocol.KITE_FLOWN, [_kite]))
	if who.flow.distance_to(_flow) > FLOW_TOLD:
		_flow = who.flow
		out.append(_event(Protocol.FLOW, [_flow]))
	var fight: Array = session.fights.view(who.id)
	if fight != _fight:
		_fight = fight
		out.append(_event(Protocol.FIGHT, fight))
	if _knowledge:
		_knowledge = false
		var knows: Dictionary = workshop.knowledge.to_dict()
		var fresh := {}
		for part: String in knows:
			if _knows.get(part) != knows[part]:
				fresh[part] = knows[part]
		_knows = knows
		if not fresh.is_empty():
			out.append(_event(Protocol.KNOWLEDGE, [fresh]))
	if not _finds.is_empty():
		# (What the bag held as the player came in is no news.)
		if not _all and _finds.size() <= Protocol.FINDS_MOST:
			out.append(_event(Protocol.FINDS, _finds.keys().map(func(id: String) -> Array: return [id] + _finds[id])))
		_finds.clear()
	if _album_all or not _album.is_empty():
		out.append(_album_event())
	if _melodies:
		_melodies = false
		out.append(_event(Protocol.MELODIES, [Music.mine(who)]))
	var now_s := Time.get_ticks_msec() / 1000.0
	if _effects_seen < 0.0 or now_s - _effects_seen >= EFFECTS_EVERY:
		_effects_seen = now_s
		var effects: Array = who.effects_now()
		if effects != _effects:
			_effects = effects
			out.append(_event(Protocol.EFFECTS, effects))
	if _skills and (_skills_now or now_s - _skills_sent >= SKILLS_EVERY):
		_skills = false
		_skills_now = false
		_skills_sent = now_s
		out.append(_event(Protocol.SKILLS, [who.skills.to_dict()]))
	if _shop:
		_shop = false
		out.append(_event(Protocol.SHOP, {"queue": workshop.queue.to_dict(), "paused": workshop.paused}))
	var now := Time.get_ticks_msec() / 1000.0
	if _clock_sent < 0.0 or now - _clock_sent >= CLOCK_EVERY:
		_clock_sent = now
		out.append(_event(Protocol.CLOCK, [session.clock.snapshot()]))
	if _phenomena:
		_phenomena = false
		out.append(_event(Protocol.PHENOMENA, [session.clock.calendar.running.duplicate(true)]))
	if _all:
		_all = false
		_far_was.clear()
		_props_queue()
		out.append(_event(Protocol.PLANS, [[] if send_world else session.plans.to_list()]))
		var boats: Array = session.actions.vessels.list.values()
		if send_world:
			boats = boats.filter(_our_boat)
		out.append(_event(Protocol.VESSELS, [boats.map(_told_boat)]))
		_sketched.clear()
		if not send_world:
			for key: Vector2i in session.drawings.chunks:
				_sketched[key] = null
			for v: Dictionary in boats:
				if Vessels.laden(v):
					out.append(_event(Protocol.VESSEL_CARGO, Vessels.cargo_record(v)))
		if not send_world:
			for a in session.wildlife.animals:
				out.append(_event(Protocol.ANIMAL, [a.id, a.kind, a.tint, a.pos]))
				if Yard.told_of(a):
					_tames[a.id] = a
				if a.limps:
					out.append(_event(Protocol.LIMP, [a.id, true]))
					_mark_trail(a, 0)
		_snapped.clear()
		_snap_all = true
		_trail_points = 0
	_props_events(out)
	if send_world:
		_world_events(out)
	# Over the loop the client's world is the server's: only which chunks to draw again.
	for key: Vector2i in _cracks:
		if not send_world:
			out.append(_event(Protocol.CRACKS, [key]))
		elif _sent.has(key):
			out.append(_event(Protocol.CRACKS, [key, session.world.cracks_of(key), session.world.built_of(key)]))
	_cracks.clear()
	if _holes:
		_holes = false
		if not send_world:
			out.append(_event(Protocol.ICE_HOLES, []))
		else:
			var holes: Array = session.ice.to_list().filter(func(h: Array) -> bool: return _sent.has(WorldData.chunk_key(h[0], h[1])))
			if holes != _holes_told:
				_holes_told = holes
				out.append(_event(Protocol.ICE_HOLES, [holes]))
	for key: Vector2i in _drops:
		# A chunk the client does not hold brings its drops with it when sent (WorldData.pack_chunk).
		if send_world and not _sent.has(key):
			continue
		out.append(_event(Protocol.DROPS, [key, session.world.drops.get(key, [])] if send_world else [key]))
	_drops.clear()
	out.append_array(outbox)
	outbox = []
	if send_world:
		_far_events(out)
		_near_events(out)
	if not _sketched.is_empty():
		_sketch_events(out)
	if room != 0 and (snap_every <= 0.0 or _snap_sent < 0.0 or now - _snap_sent >= snap_every):
		_snap_sent = now
		var snap := _snap(out)
		if not snap.is_empty():
			out.append(_event(Protocol.SNAP, snap))
	if not _tames.is_empty() and (_tames_sent < 0.0 or now - _tames_sent >= TAMES_EVERY):
		_tames_sent = now
		_tame_events(out)
	if not _packs.is_empty():
		_pack_events(out)
	if room != 0 and (_trails_sent < 0.0 or now - _trails_sent >= TRAILS_EVERY):
		_trails_sent = now
		_trail_events(out)
	if room != 0 and (people_every <= 0.0 or _people_sent < 0.0 or now - _people_sent >= people_every):
		_people_sent = now
		_people_events(out)
	# After who is seen: what is heard and worked at near names them by the numbers they were told under.
	_music_events(out)
	var crew := _crew_now(now)
	if crew != _crew:
		_crew = crew
		out.append(_event(Protocol.CREW, crew))
	if mates_every <= 0.0 or _mates_sent < 0.0 or now - _mates_sent >= mates_every:
		_mates_sent = now
		var mates := mates_now()
		if mates != _mates:
			_mates = mates
			out.append(_event(Protocol.MATES, mates))
		var roster := roster_now()
		if roster != _roster:
			_roster = roster
			out.append(_event(Protocol.ROSTER, [roster]))
			# Who of the team is in the world, and since when one who left is away.
			if session.teams.team_of(who.id) != 0:
				_team = true
		var marks: Array = session.teams.shared_for(who.id)
		if marks != _team_marks:
			_team_marks = marks
			out.append(_event(Protocol.TEAM_MARKS, [marks]))
	var sleepers: Array = session.sleepers() if who.vitals.asleep and not who.is_dead() else []
	if sleepers != _sleepers:
		_sleepers = sleepers
		out.append(_event(Protocol.SLEEPERS, [sleepers]))
	if requests.ai_debug and (_minds_sent < 0.0 or now - _minds_sent >= MINDS_EVERY):
		_minds_sent = now
		out.append(_event(Protocol.MINDS, session.wildlife.minds_near(who.position, MINDS_REACH)))
	var push: Vector3 = session.push_on(who)
	if push != Vector3.ZERO:
		out.append(_event(Protocol.PUSH, [push]))
	return out


## Puts every thing placed in the queue told on joining (_props_events), by rings of
## PROPS_RING cells round the body, nearest first: what the body bumps into and the
## chests at hand come first.
func _props_queue() -> void:
	var placed = session.placed
	var home := Vector2i(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	var rings := []
	rings.resize(PROPS_RINGS)
	for i in PROPS_RINGS:
		rings[i] = []
	var zone := []
	var reach := (Session.reach_for(who.view_half) if send_world and session.gen != null else -1) * WorldData.CHUNK
	# Over a socket a light and a stranger's thing come only with their chunk.
	for list: Array in [placed.things.filter(_ours)] if send_world else [placed.things, placed.lights]:
		for e: Dictionary in list:
			var c: Vector3i = e.cell
			var far := maxi(absi(c.x - home.x), absi(c.z - home.y))
			if far <= reach:
				zone.append(e)
			else:
				rings[mini(PROPS_RINGS - 1, far / PROPS_RING)].append(e)
	_props_left = []
	for ring: Array in rings:
		_props_left.append_array(ring)
	_props_left.append_array(zone)
	_props_zone = zone.size()
	_props_next = 0
	_props_first = true


## The land claimed: all of it through the loop, through a socket what the client may know of it (KnownLand).
func _land_events(out: Array[PackedByteArray]) -> void:
	var squares := _squares
	if send_world:
		if _squares_all:
			_known_land.clear()
			_known_land.look_at_ours()
		squares = _known_land.squares()
	elif _squares_all:
		squares = session.territory.squares_view()
	if _claims:
		_claims = false
		var claims: Array = _known_land.claims() if send_world else session.territory.claims_view()
		if not send_world or claims != _claims_told:
			_claims_told = claims
			out.append(_event(Protocol.CLAIMS, [claims]))
	if _squares_all or not squares.is_empty():
		out.append(_event(Protocol.SQUARES, [squares, _squares_all]))
	_squares_all = false
	_squares = []


## The things placed told since joining, PROPS_PIECE in a frame: the first piece in the
## joining flush whatever the room (it clears the client's copy), the others while the
## world's stream has room, PROPS_PIECES a flush. A thing is told as it is when its piece
## goes; one placed meanwhile goes as PROP, one taken out meanwhile not at all. Over a socket each is
## told from afar, but those in the chunks sent already: _near_events tells them in full.
func _props_events(out: Array[PackedByteArray]) -> void:
	var pieces := 0
	var till := _props_left.size() - (0 if _zone_full else _props_zone)
	while _props_first or _props_next < till and pieces < PROPS_PIECES and _streams():
		var list := []
		while _props_next < till and list.size() < PROPS_PIECE:
			var e: Variant = _props_left[_props_next]
			_props_next += 1
			if e is Array:
				e = e[0] if session.placed.stands(e[0]) else null
			if e == null or send_world and _sent.has(_chunk_of(e)):
				continue
			list.append(_told_far(e) if send_world else Placed.told(e))
		if list.is_empty() and not _props_first:
			break
		var b := _event(Protocol.PROPS, [list, _props_first])
		_props_first = false
		out.append(b)
		pieces += 1
		if _room > 0:
			_room = maxi(0, _room - b.size())
	if _props_next >= _props_left.size():
		_props_left = []
		_props_next = 0
		_props_zone = 0


## The cracked cells of chunk `key` and the days of its built cells, after the chunk itself
## (the client's copy starts it whole and of no known day).
func _cracks_after(out: Array[PackedByteArray], key: Vector2i) -> void:
	if session.world.cracks.has(key) or session.world.built.has(key):
		out.append(_event(Protocol.CRACKS, [key, session.world.cracks_of(key), session.world.built_of(key)]))


## The client's copy of the world: the cells changed in the chunks it holds, the chunks
## within the zone its screen needs (Session.reach_for) of the body it lacks (nearest first, CHUNKS_PER_FLUSH a flush)
## or whose looks changed, and the chunks it holds beyond its drop range.
func _world_events(out: Array[PackedByteArray]) -> void:
	var cells := []
	for cell: Vector3i in _cells:
		if _sent.has(WorldData.chunk_key(cell.x, cell.z)):
			# The material, the form of a built block over it (WorldData.forms) and whose water it is (water_kind).
			var w = session.world
			cells.append([cell, w.get_cell(cell.x, cell.y, cell.z) | w.form_at(cell.x, cell.y, cell.z) << 8 \
				| w.water_kind(cell.x, cell.y, cell.z) << Protocol.KIND_SHIFT])
	_cells.clear()
	if not cells.is_empty():
		out.append(_event(Protocol.CELLS, cells))
	var grass := []
	for cell: Vector3i in _grass:
		if _sent.has(WorldData.chunk_key(cell.x, cell.z)):
			grass.append(cell)
	_grass.clear()
	if not grass.is_empty():
		out.append(_event(Protocol.GRASS, grass))
	var fires := []
	for col: Vector2i in _fires:
		if _sent.has(WorldData.chunk_key(col.x, col.y)):
			fires.append([col, _fires[col]])
	_fires.clear()
	if not fires.is_empty():
		out.append(_event(Protocol.FIRES, fires))
	var gen = session.gen
	if gen == null:
		return
	var at: Vector3 = who.position
	var home := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	var n := 0
	for key: Vector2i in _again.keys():
		if not _streams():
			break
		_again.erase(key)
		if _sent.has(key) and gen.stage_of(key) >= WorldGen.SHAPED:
			_chunk(out, key)
			n += 1
	if _room == 0:
		return
	# As far as this player's screen needs (Session.reach_for), not every player's.
	var reach := Session.reach_for(who.view_half)
	var drop := reach + Session.DROP - Session.ZONE
	# Where the player is about to go comes after its own zone: the client builds it
	# ahead (ChunkStreamer.focus), so the jump lands in a world built.
	var homes: Array[Vector2i] = [home]
	for to: Vector3 in [Session.going_of(who), _respawn_ahead()]:
		if to.is_finite():
			var key := WorldData.chunk_key(floori(to.x / WorldData.CELL), floori(to.z / WorldData.CELL))
			if not homes.has(key):
				homes.append(key)
	var zone := [homes, reach]
	if zone != _zone:
		_zone = zone
		_zone_full = false
	elif _zone_full:
		return
	var full := true
	for h: Vector2i in homes:
		for r in range(0, reach + 1):
			if n >= CHUNKS_PER_FLUSH or not _streams():
				full = false
				break
			for dz in range(-r, r + 1):
				# Only the ring's border: its whole rows at the top and bottom, its two
				# ends in between (8r cells, not the (2r+1)² square, audit NET-3).
				var dxs: Array = range(-r, r + 1) if absi(dz) == r else [-r, r]
				for dx: int in dxs:
					if n >= CHUNKS_PER_FLUSH or not _streams():
						full = false
						break
					var key := Vector2i(h.x + dx, h.y + dz)
					if _sent.has(key):
						continue
					if gen.stage_of(key) < WorldGen.SHAPED:
						full = false
						continue
					_chunk(out, key)
					_sent[key] = true
					_came.append(key)
					n += 1
	_zone_full = full
	for key: Vector2i in _sent.keys():
		var near := false
		for h: Vector2i in homes:
			if maxi(absi(key.x - h.x), absi(key.y - h.y)) <= drop:
				near = true
				break
		if not near:
			_sent.erase(key)
			_holes = _holes or not _holes_told.is_empty()
			_sketched.erase(key)
			out.append(_event(Protocol.FORGET, [key]))


## Whether the world's stream has room for more this flush (flush's `room`).
func _streams() -> bool:
	return _room != 0


## Chunk `key` and its cracks for the client, its bytes taken from the stream's room.
func _chunk(out: Array[PackedByteArray], key: Vector2i) -> void:
	var b := _event(Protocol.CHUNK, _packed(key))
	out.append(b)
	if _room > 0:
		_room = maxi(0, _room - b.size())
	_cracks_after(out, key)


## The things of the player's own and their team's out of the client's chunks that came, went or changed as seen from
## afar since the last flush (_far_was).
func _far_events(out: Array[PackedByteArray]) -> void:
	for name: Array in _far_was:
		var e: Dictionary = session.placed.by_key(name[2], name[1])
		var now: Variant = _far_record(e) if not e.is_empty() and _ours(e) else null
		if now == _far_was[name]:
			continue
		if _far_was[name] != null:
			_unknown(name)
			out.append(_event(Protocol.PROP_GONE, [name[2], name[1]]))
		if now != null:
			out.append(_event(Protocol.PROP, [_told_far(e)]))
	_far_was.clear()


## What the client did not know of the chunks it was just sent: the things standing there in full, the lights, the
## blueprint, a forest fire, the cargo of the vessels come near. It goes after all else that happened before this
## flush, each as it is now, so it is the last word on them. The things and the blueprint go while the world's stream has
## room, FULL_MOST a flush; the others are few. Once all of a chunk is told, the flush after says so (Protocol.SEEN).
func _near_events(out: Array[PackedByteArray]) -> void:
	if not _whole.is_empty():
		out.append(_event(Protocol.SEEN, _whole))
		_whole.clear()
	for key: Vector2i in _came:
		# What stood there when the client last held the chunk and is gone since.
		for name: Array in _known.get(key, {}).keys():
			if session.placed.by_key(name[2], name[1]).is_empty():
				_unknown(name)
				out.append(_event(Protocol.PROP_GONE, [name[2], name[1]]))
		for e: Dictionary in session.placed.in_chunk(key):
			if not _in_full(e):
				_full_left.append(e)
		_queue_plan(key)
		_full_left.append(key)
		_claims = _known_land.chunk_came(key) or _claims
		var fires: Array = session.wildfire.to_list().filter(func(f: Array) -> bool: return WorldData.chunk_key(f[0].x, f[0].y) == key)
		if not fires.is_empty():
			out.append(_event(Protocol.FIRES, fires))
		_sketched[key] = null
	if not _came.is_empty():
		_holes = _holes or not session.world.ice_holes.is_empty()
		_boat_events(out)
	if _cargo_look or not _came.is_empty():
		_cargo_look = false
		for id: int in _cargo.keys():
			var v: Dictionary = session.actions.vessels.of(id)
			if v.is_empty():
				_cargo.erase(id)
			elif who.vessel == id or _holds(v.at):
				_cargo.erase(id)
				out.append(_event(Protocol.VESSEL_CARGO, Vessels.cargo_record(v)))
	_came.clear()
	var list := []
	var most := FULL_JOINING if _joining else FULL_MOST
	while _full_next < _full_left.size() and most > 0 and _streams():
		var e: Variant = _full_left[_full_next]
		_full_next += 1
		if e is Array:
			most -= _plan_piece(out, e)
			continue
		if e is Vector2i:
			if _sent.has(e):
				_whole.append(e)
			continue
		if e == null or _in_full(e):
			continue
		if _sent.has(_chunk_of(e)):
			list.append(_told_full(e))
			most -= FULL_HEAVY if e.items != null or Placed.is_light(e) else 1
		elif _ours(e) and not Placed.is_light(e):
			# Its chunk was let go of meanwhile.
			list.append(_told_far(e))
	if _full_next >= _full_left.size():
		_full_left = []
		_full_next = 0
		_joining = _joining and not _zone_full
	if not list.is_empty():
		var b := _event(Protocol.PROPS, [list, false])
		out.append(b)
		if _room > 0:
			_room = maxi(0, _room - b.size())


## What of the blueprint lies in chunk `key` (Plans.in_chunk) waits for its turn in `_full_left` in pieces: [item,
## ghost cells] and [ghost thing].
func _queue_plan(key: Vector2i) -> void:
	var here: Array = session.plans.in_chunk(key)
	for item: String in here[0]:
		var cells: Array = here[0][item]
		for i in range(0, cells.size(), PLAN_PIECE):
			_full_left.append([item, cells.slice(i, i + PLAN_PIECE)])
	for t: Dictionary in here[1]:
		_full_left.append([t])


## Tells `piece` of the blueprint (_queue_plan) as it is by now; how many things it counts for (FULL_MOST).
func _plan_piece(out: Array[PackedByteArray], piece: Array) -> int:
	var plans = session.plans
	if piece.size() == 1:
		if not _sent.has(_chunk_of(piece[0])) or not plans.has_thing(piece[0]):
			return 0
		out.append(_event(Protocol.GHOST_THING, [Plans.thing_record(piece[0])]))
		return FULL_HEAVY
	var cells: Array = piece[1].filter(func(c: Vector3i) -> bool: return plans.cells.get(c) == piece[0] and _sent.has(WorldData.chunk_key(c.x, c.z)))
	if cells.is_empty():
		return 0
	out.append(_event(Protocol.PLAN_CELLS, [cells, piece[0], plans.forms_of(cells)]))
	return ceili(cells.size() / float(FULL_GHOSTS))


## How thing or light `e` is known in `_known`: its north-west cell (its chunk), its item and what names it (Placed.key_at).
static func _name_of(e: Dictionary) -> Array:
	return [e.cell, e.item, e.key]


static func _chunk_of(e: Dictionary) -> Vector2i:
	return WorldData.chunk_key(e.cell.x, e.cell.z)


static func _chunk_at(at: Vector3) -> Vector2i:
	return WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))


## Whether thing `e` is told of wherever it stands: the player's, their team's or of the camp of the start, where everybody
## began.
func _ours(e: Dictionary) -> bool:
	return _whose.has(int(e.by)) if e.has("by") else Placed.of_start_camp(e, who.home)


func _look_whose() -> void:
	_whose.clear()
	_whose[who.id] = true
	for id: int in session.teams.members(session.teams.team_of(who.id)):
		_whose[id] = true


## Who is the player's own changed (_whose): what those new among them set down, claimed and rowed is told of wherever it is
## (Placed.far_record). What one no longer of the team has stays on the map as the client knows it, till it comes near.
func _tell_ours() -> void:
	var was := _whose.duplicate()
	_look_whose()
	if not send_world or _all or was.has_all(_whose.keys()):
		return
	for e: Dictionary in session.placed.things:
		if e.has("by") and _ours(e) and not was.has(int(e.by)) and not _in_full(e):
			_props_left.append([e])
	for v: Dictionary in session.actions.vessels.list.values():
		if _knows_of_boat(v):
			_on_vessel(v)
	_known_land.look_at_ours()
	_claims = true


## Whether the client knows thing `e` in full and as it is.
func _in_full(e: Dictionary) -> bool:
	return _known.get(_chunk_of(e), {}).get(_name_of(e), false)


## The client knows nothing more of the thing `name` (_name_of) says.
func _unknown(name: Array) -> void:
	var key := WorldData.chunk_key(name[0].x, name[0].z)
	if _known.has(key):
		_known[key].erase(name)
		if _known[key].is_empty():
			_known.erase(key)


## The record of thing `e` for a client that holds its chunk. A light is not kept in `_known`: the client lets it go
## with the chunk.
func _told_full(e: Dictionary) -> Dictionary:
	if send_world and not Placed.is_light(e):
		_known.get_or_add(_chunk_of(e), {})[_name_of(e)] = true
	return Placed.told(e)


## The record of thing `e` for a client that does not hold its chunk.
func _told_far(e: Dictionary) -> Dictionary:
	_known.get_or_add(_chunk_of(e), {}).get_or_add(_name_of(e), false)
	return _far_record(e)


func _far_record(e: Dictionary) -> Dictionary:
	return Placed.far_record(e, _ours(e))


## The first respawn point of the player lying dead (the world is made there,
## Session.zones), else INF.
func _respawn_ahead() -> Vector3:
	if not who.is_dead():
		return Vector3.INF
	var points: Array = who.respawn_points()
	return points[0][1] if not points.is_empty() else Vector3.INF


## The other players within Session.ZONE chunks of the body whom the player's eye makes out (Sight.sees): who they are
## when that changed or they came into sight (PERSON: name, worn gear, team, looks, dyes), how they
## move when that changed (PEOPLE, a compact entry), and those gone out of it, out of
## the world, into the dark, or dead (PERSON_GONE). Whether one looks at the game (Presence) is
## told with who they are: it changes seldom. Who one is goes before how one moves (2026-11-27
## audit NET-12). One who is only a shape in the dark has no name and a number made up (_number), nor is there anything
## in the entries by which a changed client would know them for one it saw before: since when they do not look at the
## game, how many works they have done.
func _people_events(out: Array[PackedByteArray]) -> void:
	var at: Vector3 = who.position
	var home := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	var here := {}
	var persons := []
	var changed := []
	var now := Time.get_ticks_msec() / 1000.0
	for p in session.players:
		if p == who or p.get("player_name") == null or p.is_dead():
			continue
		var pp: Vector3 = p.position
		var key := WorldData.chunk_key(floori(pp.x / WorldData.CELL), floori(pp.z / WorldData.CELL))
		if maxi(absi(key.x - home.x), absi(key.y - home.y)) > Session.ZONE:
			continue
		var seen: int = session.sight.sees(who, p, int(_seen.get(p.id, Sight.HIDDEN)), now)
		if seen == Sight.HIDDEN:
			continue
		here[p.id] = true
		_seen[p.id] = seen
		var named := seen == Sight.NAMED
		var was := int(_numbers.get(p.id, 0))
		if named:
			_numbers[p.id] = p.id
		var number := _number(p)
		var person := [number, p.player_name if named else "", p.inventory.gear_shown(), session.teams.together(who.id, p.id), p.looks,
			p.inventory.gear_dye, p.presence, p.presence_at if named else 0.0]
		if _persons.get(p.id) != person:
			_persons[p.id] = person.duplicate(true)
			persons.append(person + [was if was != number else 0])
		var kite := Kites.up(p)
		var flags := (Protocol.MOVING if p.is_moving else 0) | (Protocol.SWIMMING if p.body.swimming else 0) \
			| (Protocol.ON_GROUND if p.on_ground else 0) | (Protocol.KITE_UP if kite else 0) | (Protocol.HELPING if session.crews.helps.has(p.id) else 0) \
			| (Protocol.DRAWING if is_finite(p.draw_from) else 0) | (Protocol.SAFE if named and session.fights.safe(p.id) else 0) \
			| (Protocol.BITING if p.bite else 0) | (Protocol.GUARDING if p.guard != "" else 0) \
			| (Protocol.ZIPPING if not p.zip.is_empty() else 0)
		# What the hands hold as the bag allows, not as the client claims (audit NET-7).
		var e := [number, pp, p.facing, p.in_hands().duplicate(), p.active, flags] + _work_of(p, now) + [p.line, p.riding,
			Gestures.now_of(p, now), Kites.dye_of(p) if kite else "", p.line_float,
			_number(_player_of(p.carried_by)) if p.carried_by != 0 and _player_of(p.carried_by) != null else 0,
			p.steed if not send_world or _beasts.has(p.steed) else 0]
		if _people.get(p.id) != e:
			_people[p.id] = e
			changed.append(e)
	for id in _people.keys():
		if not here.has(id):
			_people.erase(id)
			_persons.erase(id)
			_seen.erase(id)
			_works.erase(id)
			_lost_sight = true
			out.append(_event(Protocol.PERSON_GONE, [_numbers[id]]))
	for id: int in _numbers.keys():
		if not _people.has(id) and not _heard.has(id) and now - float(_noted.get(id, -INF)) > NOTE_LASTS:
			_numbers.erase(id)
			_heard_at.erase(id)
			_noted.erase(id)
	if not persons.is_empty():
		out.append(_event(Protocol.PERSON, persons))
	if not changed.is_empty():
		out.append(_event(Protocol.PEOPLE, changed))


## The number player `p` is told under: their own once the player knows who they are, else one made up for this player
## alone, for as long as they are seen or heard: no changed client finds the name of a shape, or of music in the dark,
## by it in ROSTER. The one made up goes with their name once they are known (PERSON's last field), and what the player
## asks of another comes back under it (player_told).
func _number(p) -> int:
	if p == who:
		return who.id
	if not _numbers.has(p.id):
		if session.sight.sees(who, p, Sight.HIDDEN, Time.get_ticks_msec() / 1000.0) == Sight.NAMED:
			_numbers[p.id] = p.id
		else:
			_alias += 1
			_numbers[p.id] = _alias
	return _numbers[p.id]


## The player the client knows under `number` (_number), null for none: one not told of yet is known by their own number
## where the player's eye knows them by name.
func player_told(number: int):
	for id: int in _numbers:
		if _numbers[id] == number:
			return _player_of(id)
	var p = _player_of(number)
	if p == null or _numbers.has(number):
		return null
	return p if session.sight.sees(who, p, Sight.HIDDEN, Time.get_ticks_msec() / 1000.0) == Sight.NAMED else null


## The work of player `p` as PEOPLE tells it: its kind, length, count and place. One over before they came into sight is
## told as none, else the figure would do it on appearing; the count starts anywhere each time they come into sight.
func _work_of(p, now: float) -> Array:
	if not _works.has(p.id):
		_works[p.id] = [p.work[2] if now - p.work_since > WORK_FRESH else -1, randi_range(1, 1 << 20)]
	var from: Array = _works[p.id]
	var count: int = p.work[2] + from[1]
	return ["", 0.0, count, Vector3.INF] if p.work[2] == from[0] else [p.work[0], p.work[1], count, p.work[3]]


## Every other player in the world, by id: [[id, name, in a team, may be invited from here
## (not one taking invitations only from those near, farther or not known in the dark: nobody is told to be near so),
## days, skills, squares (stats_of)], …], for the tab «Команда» to invite from (Protocol.ROSTER).
func roster_now() -> Array:
	var out := []
	for p in session.players:
		if p == who or p.get("player_name") == null:
			continue
		var far: bool = session.teams.near_only.has(p.id) and (p.position.distance_to(who.position) > Requests.TEAM_REACH
			or player_told(p.id) == null)
		out.append([p.id, p.player_name, session.teams.team_of(p.id) != 0, not far] + stats_of(p.id))
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## A little of what player `id` has done in the world, for the tab «Команда» and the
## player's card (queue 2ж item 4): [whole game days lived, the sum of their skills' levels,
## the squares of the land they claimed] (Territory.played, skilled, held_by).
func stats_of(id: int) -> Array:
	var t = session.territory
	return [int(float(t.played.get(id, 0.0))), int(t.skilled.get(id, 0)), t.held_by(id)]


## The player's team as Teams.view tells it, each member's entry [id, name] followed by
## [whole seconds since they left the world (-1: in it now, or never seen leaving), days,
## skills, squares (stats_of)] (Protocol.TEAM).
func team_view() -> Dictionary:
	var v: Dictionary = session.teams.view(who.id)
	if v.is_empty():
		return v
	var here := {}
	for p in session.players:
		here[p.id] = true
	var now := Time.get_unix_time_from_system()
	for m: Array in v.members:
		m.append(-1 if here.has(m[0]) else session.teams.away(m[0], now))
		m.append_array(stats_of(m[0]))
	return v


## The player's teammates alive in the world, wherever they are, by id: [[id, name,
## column], …] ([] in no team), and the sacks of their deaths still lying ([[id, name,
## column], …]), for the map (Protocol.MATES).
func mates_now() -> Array:
	var out := []
	var sacks := []
	if session.teams.team_of(who.id) == 0:
		return [out, sacks]
	for p in session.players:
		if p == who or p.get("player_name") == null or not session.teams.together(who.id, p.id):
			continue
		for at: Vector3 in p.sacks:
			sacks.append([p.id, p.player_name, Vector2i(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))])
		if p.is_dead():
			continue
		var pp: Vector3 = p.position
		out.append([p.id, p.player_name, Vector2i(floori(pp.x / WorldData.CELL), floori(pp.z / WorldData.CELL))])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return [out, sacks]


## The teams of players `ids` changed: this player's own when among them (the PEOPLE
## entries say who is in it).
func _on_team(ids: Array) -> void:
	# A claim's name is its team's.
	_claims = true
	_land_due = true
	if ids.has(who.id):
		_team = true
		_invites = true
		_tell_ours()
		# Whose saddlebags the player reaches into changed with it.
		for a in session.riding.wearing.values():
			if a.bags != null:
				_packs[a.id] = a
	# The dead may come back at other fires now (Character.find_respawns).
	if who.is_dead():
		_you = true


func _on_claims() -> void:
	_claims = true
	_land_due = true


func _on_squares(list: Array) -> void:
	_land_due = true
	if send_world:
		_known_land.changed(list)
	if not _squares_all:
		_squares.append_array(list)


## Player `to` was invited to a team (or by this one).
func _on_invited(to: int, from: int, _name: String) -> void:
	if to == who.id or from == who.id:
		_invites = true


## The duels or challenges of players `ids` changed: this player's when among them.
func _on_duel(ids: Array) -> void:
	if ids.has(who.id):
		_duel = true


## Who carries whom, or an asking to, changed for players `ids`: this player's when among them.
func _on_carry(ids: Array) -> void:
	if ids.has(who.id):
		_carry = true


## The rope a player of `ids` tied, or their ride, changed: this player's when among them.
func _on_zip(ids: Array) -> void:
	if ids.has(who.id):
		_zip = true


## Players `ids` thanked or were thanked: this one when among them.
func _on_thanks(ids: Array) -> void:
	if ids.has(who.id):
		_thanks = true


## The list of needs of players `ids` changed: this one's when among them.
func _on_errands(ids: Array) -> void:
	if ids.has(who.id):
		_errands = true


func _on_place_names(entries: Array) -> void:
	if not _names_all:
		_names.append_array(entries)


func _on_place_moved(them) -> void:
	if them == who:
		_place_here = true


## What player `id` rides, or its strength, changed (Riding.changed).
func _on_ride(id: int) -> void:
	if id == who.id:
		_ride = true


## A duel of players `ids` ended near this player (Duels.HEARD), who was not in it: a line of
## the server in the chat.
func _on_duel_ended(how: String, names: Array, ids: Array, at: Vector3) -> void:
	if not ids.has(who.id) and who.position.distance_to(at) <= session.duels.HEARD:
		hear(0, "", Lang.line(how, names))


## This player's duel ended for them as `outcome` (Duels.over): DUEL_OVER, for the big word at its end.
func _on_duel_over(id: int, outcome: String) -> void:
	if id == who.id:
		_push(Protocol.DUEL_OVER, [outcome])


## The trades or askings of players `ids` changed: this player's when among them.
func _on_trade(ids: Array) -> void:
	if ids.has(who.id):
		_trade = true


## Player `id` now takes invitations only from one near, or from anyone: told back to them.
func _on_near_changed(id: int) -> void:
	if id == who.id:
		_invites = true


## The CHUNK args of chunk `key`: its record, var_to_bytes and zstd.
func _packed(key: Vector2i) -> Array:
	var raw := var_to_bytes(session.gen.pack(key))
	return [key, raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD)]


## The entries of a SNAP: the animals that stepped since the last flush and are not
## where they were last told to be. Over a socket an animal comes into the client's world (ANIMAL, into `out`, before
## its entry) when it is first within the zone, and leaves it (ANIMAL_GONE) BEAST_LEFT chunks past it: the client
## knows of none farther off, and none stands there where it was last seen.
func _snap(out: Array[PackedByteArray]) -> Array:
	var snap := []
	# Only those that stepped in the last tick (Wildlife.moved) and those born since can
	# have moved: not every animal, every flush. After a full flush, all of them.
	var wild = session.wildlife
	# A copy: those coming near are added to it.
	var those: Array = wild.animals.duplicate() if _snap_all else wild.moved + _born
	_snap_all = false
	_born = []
	var home := WorldData.chunk_key(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	var reach := Session.reach_for(who.view_half) + 1
	if home != _snap_home or _lost_sight:
		_snap_home = home
		_lost_sight = false
		# The body moved away from those standing still, or their owner went out of sight.
		those.append_array(_beasts.values())
	for a in _far_ones.values():
		if a.gone:
			_far_ones.erase(a.id)
		elif not _far(a, home, reach):
			_far_ones.erase(a.id)
			those.append(a)
	for a in those:
		if a.gone:
			continue
		# One beyond the chunks the player is sent is not drawn there: told once it comes
		# near (2026-11-14 audit WA-062: every animal near anyone went to everyone).
		var hidden := send_world and _with_unknown(a)
		if hidden or _far(a, home, reach):
			_far_ones[a.id] = a
			if _beasts.has(a.id) and (hidden or _far(a, home, reach + BEAST_LEFT)):
				_beasts.erase(a.id)
				_snapped.erase(a.id)
				_pack_told.erase(a.id)
				out.append(_event(Protocol.ANIMAL_GONE, [a.id]))
			continue
		if send_world and not _beasts.has(a.id):
			_beasts[a.id] = a
			out.append(_event(Protocol.ANIMAL, [a.id, a.kind, a.tint, a.pos]))
			# The client forgot whose it is and the way it came by with ANIMAL_GONE.
			if Yard.told_of(a):
				_on_tame(a)
			if a.limps:
				out.append(_event(Protocol.LIMP, [a.id, true]))
			_mark_trail(a, 0)
		var old: Variant = _snapped.get(a.id)
		if old != null and (a.away != 0.0 or _same_snap(old, a, session.wildlife.after(a, who))):
			continue
		var s := [a.id, a.pos, a.lift, a.facing, a.flying, a.perched, a.moving, a.hop, a.left, a.near, a.state,
			session.wildlife.after(a, who)]
		if _snapped.get(a.id) != s:
			_snapped[a.id] = s
			snap.append(s)
	return snap


## Whether animal `a` goes with a stranger of whom the player does not know who they are (Sight: out of sight in the
## dark, or a shape with no name): it would show where they are, and whose it is would tell who, so it is not told of
## until they are known. The same with one they ride, whosever it is.
func _with_unknown(a) -> bool:
	if a.rider != 0:
		return a.rider != who.id and not (_seen.has(a.rider) and _numbers.get(a.rider) == a.rider)
	if a.owner < 0 or a.owner == who.id or a.stay.is_finite() or _seen.has(a.owner) and _numbers.get(a.owner) == a.owner:
		return false
	var p = _player_of(a.owner)
	return p != null and not p.is_dead() and p.position.distance_to(a.pos) < BESIDE * WorldData.CELL


## The way of beast `a` is another from its point numbered `from` on than the player was told (BeastWays.changed).
func _mark_trail(a, from: int) -> void:
	if (_trail_points > 0 or a.limps) and BeastWays.leaves(a):
		_trails[a.id] = [a, mini(from, _trails[a.id][1] if _trails.has(a.id) else from)]


## Tells the ways the wild beasts in the player's zone came by, as far back as their skill shows a trail
## (SkillSet.trail_reach; Protocol.TRAIL): nothing to one who reads none, all of them anew once the skill shows more.
func _trail_events(out: Array[PackedByteArray]) -> void:
	var points := floori(who.skills.trail_reach() * WorldData.CELL / BeastWay.STRIDE)
	if points != _trail_points:
		_trail_points = points
		_trails.clear()
		for a in (_beasts.values() if send_world else session.wildlife.animals):
			_mark_trail(a, 0)
	if _trails.is_empty():
		return
	var home := WorldData.chunk_key(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	var reach := Session.reach_for(who.view_half) + 1
	for due: Array in _trails.values():
		var a = due[0]
		if not BeastWays.leaves(a) or send_world and not _beasts.has(a.id):
			_trails.erase(a.id)
			continue
		var way: BeastWay = null if _far(a, home, reach) else session.ways.of(a)
		if way == null:
			continue
		_trails.erase(a.id)
		var shown := points
		if a.limps:
			# Its way since it was hurt is read by everybody.
			shown = maxi(points, clampi(way.end() - way.hurt_from, 1, BeastWay.LIMPING))
		if shown <= 0:
			continue
		var from := maxi(maxi(due[1], way.first), way.end() - shown)
		out.append(_event(Protocol.TRAIL, [a.id, from, way.points.slice(from - way.first)]))


## Tells how the tame animals that changed since they were last told of are kept (Protocol.TAME): those within the
## player's zone, the others once they come there. Over a socket only of those the client knows (_beasts): _snap
## notes one as it comes near.
func _tame_events(out: Array[PackedByteArray]) -> void:
	var home := WorldData.chunk_key(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	var reach := Session.reach_for(who.view_half) + 1
	for a in _tames.values():
		if a.gone or not Yard.told_of(a) or send_world and not _beasts.has(a.id):
			_tames.erase(a.id)
		elif not _far(a, home, reach):
			_tames.erase(a.id)
			out.append(_event(Protocol.TAME, [a.id, a.owner, a.owner_name, a.stay.is_finite(), session.yard.shown(a)]))


## Tells what the saddlebags whose contents changed hold (Protocol.PACK), to those who keep the animal: once it is within the
## player's zone, and that they are off it.
func _pack_events(out: Array[PackedByteArray]) -> void:
	var home := WorldData.chunk_key(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	var reach := Session.reach_for(who.view_half) + 1
	for a in _packs.values():
		if a.gone or send_world and not _beasts.has(a.id):
			_packs.erase(a.id)
		elif not _far(a, home, reach):
			_packs.erase(a.id)
			var holds: bool = a.bags != null and session.actions.keeps(who, a)
			if holds or _pack_told.has(a.id):
				out.append(_event(Protocol.PACK, [a.id, a.bags.to_dict() if holds else {}]))
			if holds:
				_pack_told[a.id] = true
			else:
				_pack_told.erase(a.id)


## Whether animal `a` is more than `reach` chunks from chunk `home` (each way).
static func _far(a, home: Vector2i, reach: int) -> bool:
	var key := WorldData.chunk_key(floori(a.pos.x / WorldData.CELL), floori(a.pos.z / WorldData.CELL))
	return maxi(absi(key.x - home.x), absi(key.y - home.y)) > reach


## Whether animal `a` stands as entry `old` told: no Array is made for one that did
## not move (most stand still most frames, and over the loop this runs every frame).
static func _same_snap(old: Array, a, after: bool) -> bool:
	return old[11] == after and old[1] == a.pos and old[10] == a.state and old[3] == a.facing and old[6] == a.moving \
		and old[7] == a.hop and old[2] == a.lift and old[4] == a.flying and old[5] == a.perched \
		and old[8] == a.left and old[9] == a.near


## Whether the body's state differs from the last told (no Array made a frame).
func _vitals_changed() -> bool:
	var v = who.vitals
	return _vitals.size() != 17 or _vitals[15] != ceili(v.air) or _vitals[16] != ceili(v.air_most) or _vitals[14] != ceili(v.spores) or _vitals[13] != ceili(v.sway) or _vitals[10] != ceili(v.visions) or _vitals[11] != v.most or _vitals[12] != v.extra or _vitals[8] != v.energy or _vitals[9] != v.asleep or _vitals[0] != v.health or _vitals[1] != v.satiety or _vitals[2] != v.stamina \
		or _vitals[3] != v.hunger or _vitals[4] != v.hurt_by or _vitals[5] != v.warmth or _vitals[6] != v.wet or _vitals[7] != v.water


func _vitals_now() -> Array:
	var v = who.vitals
	return [v.health, v.satiety, v.stamina, v.hunger, v.hurt_by, v.warmth, v.wet, v.water, v.energy, v.asleep, ceili(v.visions), v.most, v.extra, ceili(v.sway), ceili(v.spores), ceili(v.air), ceili(v.air_most)]


func _push(kind: String, args: Variant) -> void:
	outbox.append(_event(kind, args))


static func _event(kind: String, args: Variant) -> PackedByteArray:
	return Protocol.encode(Protocol.event(kind, args))


func _mark_you() -> void:
	_you = true


func _mark_bag() -> void:
	_bag = true


func _mark_shop() -> void:
	_shop = true


func _on_phenomena() -> void:
	_phenomena = true


func _on_learned(_id: String) -> void:
	_knowledge = true


func _on_noted(_kind: String, _id: String, _fact: String) -> void:
	_knowledge = true


## The player got thing `id` of a collection (Knowledge.find).
func _on_find(id: String, size: int, new: bool) -> void:
	var f: Array = _finds.get(id, [0, false])
	_finds[id] = [maxi(f[0], size), f[1] or new]
	# The book is told of a kind never had before (no recipe may come of it).
	_knowledge = _knowledge or new


func _on_album(id: String) -> void:
	_album[id] = true


func _on_album_reread() -> void:
	_album_all = true


## A deed brought `n` parts of card `id` to player `p` (CardDeeds.paid).
func _on_card_paid(p, id: String, n: int) -> void:
	if p == who:
		_album_came[id] = int(_album_came.get(id, 0)) + n


## What changed in the album since told (Protocol.ALBUM).
func _album_event() -> PackedByteArray:
	var told := {}
	for id: String in who.album.have if _album_all else _album:
		if id != "":
			told[id] = who.album.of(id)
	var came := []
	for id: String in _album_came:
		came.append([id, _album_came[id]])
	var event := _event(Protocol.ALBUM, [_album_all, told, who.album.wild, came])
	_album_all = false
	_album.clear()
	_album_came.clear()
	return event


## A thing was made, or its materials laid into a station to be made there: the client's sound of it. What the queue made
## while they were away is told in a line, all at once (AwayWork).
func _on_made(r: Dictionary) -> void:
	if not workshop.catching_up():
		_push(Protocol.MADE, [r.id])


func _on_said(text: String) -> void:
	_push(Protocol.SAY, [text])


func _on_laid(key: Vector2i) -> void:
	_drops[key] = true


func _on_drops(key: Vector2i) -> void:
	_drops[key] = true


func _on_sketched(key: Vector2i, faces: Array) -> void:
	if send_world and not _sent.has(key):
		return
	if not _sketched.has(key):
		_sketched[key] = {}
	if _sketched[key] != null:
		for f: Vector4i in faces:
			_sketched[key][f] = true


## The drawings not told yet, a chunk at a time while the world's stream has room.
func _sketch_events(out: Array[PackedByteArray]) -> void:
	for key: Vector2i in _sketched.keys():
		if send_world and not _streams():
			return
		var faces: Variant = _sketched[key]
		_sketched.erase(key)
		if send_world and not _sent.has(key) or faces == null and not session.drawings.chunks.has(key):
			continue
		var b := _event(Protocol.SKETCHED, [key, session.drawings.pack(key, null if faces == null else faces.keys())])
		out.append(b)
		if _room > 0:
			_room = maxi(0, _room - b.size())


func _on_holes() -> void:
	_holes = true


## Cells fallen and things fallen apart within the screen's reach of the player are told
## (Protocol.CRUMBLED), for the dust.
func _on_crumbled(cells: Array[Vector3i], mats: PackedInt32Array) -> void:
	var near: Array = []
	var near_mats := PackedInt32Array()
	var at: Vector3 = who.position / WorldData.CELL
	var reach := float((Session.reach_for(who.view_half) + 1) * WorldData.CHUNK)
	for i in cells.size():
		if Vector2(cells[i].x - at.x, cells[i].z - at.z).length() <= reach:
			near.append(cells[i])
			near_mats.append(mats[i])
	if not near.is_empty():
		outbox.append(_event(Protocol.CRUMBLED, [near, near_mats]))


func _on_cracks(cells: Array[Vector3i], _on: bool) -> void:
	for cell in cells:
		_cracks[WorldData.chunk_key(cell.x, cell.z)] = true


func _on_cell(cell: Vector3i) -> void:
	if send_world:
		_cells[cell] = true


func _on_cells(cells: Array[Vector3i]) -> void:
	if send_world:
		for cell in cells:
			_cells[cell] = true


func _on_looks(key: Vector2i) -> void:
	if send_world:
		_again[key] = true


func _on_grass(cell: Vector3i) -> void:
	if send_world:
		_grass[cell] = true


## A forest fire caught or went out in a column (Wildfire): told with the next flush.
func _on_fire(col: Vector2i, fire: Array) -> void:
	if send_world:
		_fires[col] = fire


## Lightning struck within the screen's reach of the player: the bolt and its thunder.
func _on_struck(at: Vector3) -> void:
	if not send_world:
		return
	var reach := float((Session.reach_for(who.view_half) + 1) * WorldData.CHUNK) * WorldData.CELL
	if Vector2(at.x - who.position.x, at.z - who.position.z).length() <= reach:
		_push(Protocol.STRIKE, [at])


## Spores puffed out where the client holds the world are seen there.
func _on_spores(at: Vector3) -> void:
	if send_world and _sent.has(WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))):
		_push(Protocol.SPORES, [at])


## Only the one who took it sees it fly into their bag.
func _on_taken(id: String, from: Vector3, by: Object) -> void:
	if send_world and by == who:
		_push(Protocol.TAKEN, [id, from])


func _on_moved(at: Vector3) -> void:
	_push(Protocol.TELEPORT, [at])


func _on_vessel(v: Dictionary) -> void:
	if not send_world or _knows_of_boat(v):
		_push(Protocol.VESSEL, _told_boat(v))
		_cargo_look = _cargo_look or _cargo.has(v.id)
	elif _boats.has(v.id) and _holds(_boats[v.id][0]):
		# Sailed out of the client's chunks.
		_boats.erase(v.id)
		_push(Protocol.VESSEL_GONE, [v.id])


func _on_vessel_gone(id: int) -> void:
	_cargo.erase(id)
	if send_world:
		if not _boats.has(id) or not (_boats[id][1] or _holds(_boats[id][0])):
			return
		_boats.erase(id)
	_push(Protocol.VESSEL_GONE, [id])


## Whether the client is told where vessel `v` is as it goes: the player's own (they rowed it last, Vessels.take_oars),
## their team's, the one they sit in, one nobody rowed since that is kept, any in the chunks the client holds.
func _knows_of_boat(v: Dictionary) -> bool:
	return _our_boat(v) or _holds(v.at)


func _our_boat(v: Dictionary) -> bool:
	return who.vessel == v.id or v.by == Vessels.NOBODY or _whose.has(v.by)


## Whether the client holds the chunk of place `at` (world units).
func _holds(at: Vector3) -> bool:
	return _sent.has(_chunk_at(at))


## The record of vessel `v` for the client, which knows it from now on (`_boats`).
func _told_boat(v: Dictionary) -> Array:
	if send_world:
		if not _boats.has(v.id) and Vessels.laden(v):
			_cargo[v.id] = true
			_cargo_look = true
		_boats[v.id] = [v.at, _our_boat(v)]
	var r := Vessels.record(v)
	if send_world and not _our_boat(v):
		# Not who: that would name the shape at its oars in the dark (Sight).
		r[4] = Vessels.ANOTHER
	return r


## The vessels in the chunks just sent (`_came`), and those that lay there when the client last held them, gone since.
func _boat_events(out: Array[PackedByteArray]) -> void:
	for id: int in _boats.keys():
		var v: Dictionary = session.actions.vessels.of(id)
		if _came.has(_chunk_at(_boats[id][0])) and (v.is_empty() or not _knows_of_boat(v)):
			_boats.erase(id)
			out.append(_event(Protocol.VESSEL_GONE, [id]))
	for v: Dictionary in session.actions.vessels.list.values():
		if _came.has(_chunk_at(v.at)) and (not _boats.has(v.id) or _boats[v.id][0] != v.at):
			out.append(_event(Protocol.VESSEL, _told_boat(v)))


## What a vessel carries changed: told over a socket once it is in a chunk the client holds, or the player's own
## (_near_events).
func _on_vessel_cargo(id: int) -> void:
	var v: Dictionary = session.actions.vessels.of(id)
	if v.is_empty():
		return
	if send_world:
		_cargo[id] = true
		_cargo_look = true
	else:
		_push(Protocol.VESSEL_CARGO, Vessels.cargo_record(v))


func _on_knocked(dir: Vector2, speed: float, hop: float) -> void:
	_push(Protocol.KNOCK, [dir, speed, hop])


func _on_placed(e: Dictionary) -> void:
	_watch_chest(e)
	if _near_thing(e):
		_push(Protocol.PROP, [_told_full(e)])
	elif _ours(e) and not Placed.is_light(e) and not _far_was.has(_name_of(e)):
		# Another of the kind the client saw there before is not this one.
		_far_was[_name_of(e)] = {} if _known.get(_chunk_of(e), {}).has(_name_of(e)) else null
	_fire_moved(e)


## A fire came or went: the dead are told where they may come back now.
func _fire_moved(e: Dictionary) -> void:
	if e.has("by") and who.is_dead():
		_you = true


func _on_removed(e: Dictionary) -> void:
	# Not told any more if it was still to go.
	for queue: Array in [[_props_left, _props_next], [_full_left, _full_next]]:
		for i in range(queue[1], queue[0].size()):
			if is_same(queue[0][i], e):
				queue[0][i] = null
				break
	if e.items != null and e.items.changed.is_connected(_chest_call(e)):
		e.items.changed.disconnect(_chest_call(e))
	# A light is known only in the chunks the client holds; that a stranger's thing is gone is told with its chunk.
	if _near_thing(e):
		_unknown(_name_of(e))
		_push(Protocol.PROP_GONE, [e.key, e.item])
	elif _ours(e) and not Placed.is_light(e) and not _far_was.has(_name_of(e)):
		_far_was[_name_of(e)] = _far_record(e) if _known.get(_chunk_of(e), {}).has(_name_of(e)) else null
	_fire_moved(e)


func _on_lit(e: Dictionary) -> void:
	if _near_thing(e):
		_push(Protocol.PROP_LIT, [e.key, e.lit])


func _on_opened(e: Dictionary) -> void:
	if _near_thing(e):
		_push(Protocol.PROP_OPENED, [e.key, not e.shutters.shut if e.has("shutters") else e.open])


## A bell rang (Placed.ring): heard by this player within its `bell.reach` across the ground, its
## mark kept on their minimap for its `bell.call` when they or a teammate rang it. Told over the
## loop too: the team is the server's to know.
## The melodies played within Music.HEARD of the player, the player's own too: one begun or
## come within hearing is told whole with how far it is (MUSIC), one ended or gone out of
## hearing is stopped (MUSIC_STOP).
func _music_events(out: Array[PackedByteArray]) -> void:
	var music = session.music
	var now := Time.get_ticks_msec() / 1000.0
	var near := {}
	for p in session.players:
		if music.playing.has(p.id) and _hears(p.position):
			near[p.id] = true
			var show: Dictionary = music.playing[p.id]
			if _heard.get(p.id, -1.0) != show.since:
				_heard[p.id] = show.since
				var lead = _player_of(int(show.lead))
				out.append(_event(Protocol.MUSIC, [_number(p), show.item, show.melody, show.part, now - float(show.since),
					_number(lead) if lead != null else 0, float(show.since)]))
			var place := _place_heard(p)
			if not place.is_empty():
				out.append(_event(Protocol.MUSIC_AT, place))
	for id: int in _heard.keys():
		if not near.has(id):
			_heard.erase(id)
			out.append(_event(Protocol.MUSIC_STOP, [_numbers.get(id, id)]))


## Where player `p`, heard but not seen (their music from the dark), is told to play: [number, place], [] when they are
## seen, are the player themself, or were told there already. The place is only as true as an ear is (HEARD_STEP).
func _place_heard(p) -> Array:
	if p == who or _people.has(p.id):
		_heard_at.erase(p.id)
		return []
	var at: Vector3 = p.position.snapped(Vector3.ONE * HEARD_STEP)
	if _heard_at.get(p.id) == at:
		return []
	_heard_at[p.id] = at
	return [_number(p), at]


## Whether music played at `at` (world units) is heard by the player.
func _hears(at: Vector3) -> bool:
	return Vector2(at.x - who.position.x, at.z - who.position.z).length() <= Music.HEARD * WorldData.CELL


## The player's figure swings along with the one they help (Crews.helped).
func _on_helped(id: int, kind: String, seconds: float, at: Vector3) -> void:
	if id == who.id:
		_push(Protocol.CREW_SWING, [kind, seconds, at])


func _on_melody_saved(id: int) -> void:
	if id == who.id:
		_melodies = true


## A live key of another player within hearing held or let go (the player's own sounded
## at once on their device). A let-go is told even from a player gone out of hearing.
func _on_music_note(id: int, item: String, semi: int, on: bool) -> void:
	var p = _player_of(id)
	if id == who.id or p == null or not (_hears(p.position) if on else _numbers.has(id)):
		return
	var number := _number(p)
	var place := _place_heard(p)
	if not place.is_empty():
		_push(Protocol.MUSIC_AT, place)
	_noted[id] = Time.get_ticks_msec() / 1000.0
	_push(Protocol.MUSIC_NOTE, [number, item, semi, on])


## The works near the player may join and how their own group goes (Protocol.CREW), at `now`: only of those they see.
func _crew_now(now: float) -> Array:
	var crews = session.crews
	var near := []
	for w: Array in crews.joinable(who, now):
		if _people.has(w[0]):
			near.append([_numbers[w[0]], w[1], w[2]])
	var lead = _player_of(int(crews.helps.get(who.id, 0)))
	return [near, _number(lead) if lead != null else 0, who.crew_pace, crews.helpers_of(who.id).size()]


## The player of id `id` in the session, null for none.
func _player_of(id: int):
	for p in session.players:
		if p.id == id:
			return p
	return null


## Player `by` called their team to column `cell` (Teams.call_here): told to this player when
## they are in that team (the caller too) and within Teams.CALL_REACH of the column or of the
## caller. Told over the loop too: the team is the server's to know.
func _on_called(by: int, cell: Vector2i) -> void:
	var caller = _player_of(by)
	if caller == null or not session.teams.together(by, who.id):
		return
	var at := Vector2((cell.x + 0.5) * WorldData.CELL, (cell.y + 0.5) * WorldData.CELL)
	var me := Vector2(who.position.x, who.position.z)
	var reach: float = session.teams.CALL_REACH
	if me.distance_to(at) > reach and me.distance_to(Vector2(caller.position.x, caller.position.z)) > reach:
		return
	_push(Protocol.CALLED, [by, str(caller.get("player_name") if caller.get("player_name") != null else ""), cell,
		session.teams.CALL_TIME])


## Player `from` passed this player a piece of their explored map (Teams.pass_map): told as it came.
func _on_map_passed(from: int, to: int, piece: Variant, data: PackedByteArray) -> void:
	if to == who.id:
		_push(Protocol.MAP_PIECE, [from, piece, data])


func _on_rang(e: Dictionary, by: int, item: String) -> void:
	var it := Items.get_item(item)
	var at: Vector3 = session.placed.center(e)
	var reach := float(it.get("bell", {}).get("reach", 0.0)) * WorldData.CELL
	if Vector2(at.x - who.position.x, at.z - who.position.z).length() > reach:
		return
	_push(Protocol.RANG, [at, reach, float(it.get("bell", {}).get("call", 0.0)) if session.teams.together(by, who.id) else 0.0, str(it.get("bell", {}).get("sound", ""))])


## A player was hit by another (Fights.struck).
func _on_struck_by_hand(to, from: Vector3, damage: float, item: String) -> void:
	_tell_hurt(to, from, damage, "player:" + item)


func _on_mauled(a, to, damage: float) -> void:
	_tell_hurt(to, a.pos, damage, "animal:" + a.kind)


## `to`, this player or one they see, was hurt by `damage` points from `from` by `what` (Protocol.HURT).
func _tell_hurt(to, from: Vector3, damage: float, what: String) -> void:
	var last: bool = to.vitals.is_dead()
	if to == who:
		_push(Protocol.HURT, [0, from, ceili(damage), what, last])
	elif "id" in to and _people.has(to.id):
		_push(Protocol.HURT, [_number(to), from, ceili(damage), what, last])


## A shield took a blow (Guards.blocked): the player's own, or that of one they see.
func _on_blocked(by, id: String, from: Vector3, up: bool) -> void:
	if by == who:
		_push(Protocol.BLOCKED, [0, id, from, up])
	elif _people.has(by.id):
		_push(Protocol.BLOCKED, [_number(by), id, from, up])


## The lead of a hungry pack howls (WildlifePack): told to all who hear it.
## A dog and a beast at each other: the bitten one flinches as one run upon a spear does.
func _on_nipped(a, other) -> void:
	if _beasts.has(other.id) if send_world else other.near:
		_push(Protocol.SPITTED, [other.id, a.pos])


func _on_howled(a, on) -> void:
	if who.position.distance_to(a.pos) < session.wildlife.HOWL_REACH:
		_push(Protocol.HOWL, [a.id, a.pos, on == who])
		if on == null:
			who.nag("howl", "[wolves_howl_near]")


## Tame bird `a` warns of `beast` (Companions): its owner is told where the beast is, the others who see the bird that it cries; so is the owner of a dog that barks at no beast (null).
func _on_warned(a, beast) -> void:
	if a.owner == who.id and beast != null:
		_push(Protocol.WARNED, [a.id, beast.id, beast.kind, beast.pos])
	elif _beasts.has(a.id) if send_world else a.near:
		_push(Protocol.WARNED, [a.id, 0, "", a.pos])


func _on_spitted(a, by) -> void:
	if by == who or _people.has(by.id):
		_push(Protocol.SPITTED, [a.id, by.position])


## A sky lantern was let go (SkyLanterns.let_go): told to those who may see it on its way.
func _on_lantern(flight: Array) -> void:
	if who.position.distance_to(flight[1]) < SkyLanterns.SEEN:
		_push(Protocol.LANTERN_FLEW, flight)


## A stone flies over the world (Meteorites.flew): where it comes down is told to one who sees it strike, else on which side.
func _on_meteor(f: Dictionary) -> void:
	var near: bool = session.meteorites.strikes_by(f, who)
	var col: Vector2i = f.at if near else f.circle
	var y: float = (f.level + 1) * WorldData.CELL if near else who.position.y
	_push(Protocol.METEOR, [Vector3((col.x + 0.5) * WorldData.CELL, y, (col.y + 0.5) * WorldData.CELL), near])


## A whale's course (Whales.swims) for the one near it.
func _on_whale(to, w: Dictionary) -> void:
	if to == who:
		_push(Protocol.WHALE, session.whales.record(w))


## A ball rolls (Placed.kicked): seen where the client holds the chunk it lay in; only what is drawn, its record stays.
func _on_kicked(e: Dictionary, at: Vector3, way: Vector2) -> void:
	if not send_world or _sent.has(_chunk_of(e)):
		_push(Protocol.BALL, [e.cell, at, way])


## Whether a change of thing `e` is told as it happens: over the loop, or in a chunk the client holds; else the thing
## is told in full again with that chunk (_known, _near_events).
func _near_thing(e: Dictionary) -> bool:
	if not send_world or _sent.has(_chunk_of(e)):
		return true
	var there: Dictionary = _known.get(_chunk_of(e), {})
	if there.has(_name_of(e)):
		there[_name_of(e)] = false
	return false


## Ghost cells of the blueprint came or went (Plans.changed; none: all read anew, on loading).
## A blueprint read anew goes to the client whole: single player's link is made and sends
## its first PLANS before the save is put into the session (SaveGame.restore_world), and the
## blueprint left unbuilt came back on the server but not on the screen. Over a socket only what lies in the chunks the
## client holds is told.
func _on_plan(cells: Array, item: String) -> void:
	if _all:
		return
	if cells.is_empty():
		_push(Protocol.PLANS, [[] if send_world else session.plans.to_list()])
		for key: Vector2i in _sent:
			_queue_plan(key)
		return
	if send_world:
		cells = cells.filter(func(c: Vector3i) -> bool: return _sent.has(WorldData.chunk_key(c.x, c.z)))
	if not cells.is_empty():
		_push(Protocol.PLAN_CELLS, [cells, item, session.plans.forms_of(cells) if item != "" else []])


## A ghost thing of the blueprint was set or went (Plans.thing_changed).
func _on_plan_thing(t: Dictionary, came: bool) -> void:
	if _all or send_world and not _sent.has(WorldData.chunk_key(t.cell.x, t.cell.z)):
		return
	if came:
		_push(Protocol.GHOST_THING, [Plans.thing_record(t)])
	else:
		_push(Protocol.GHOST_THING_GONE, [t.key])


func _on_fuel(e: Dictionary) -> void:
	if _near_thing(e):
		_push(Protocol.PROP_FUEL, [e.key, e.fuel, e.warm] if e.has("warm") else [e.key, e.fuel])


func _on_water(e: Dictionary) -> void:
	if _near_thing(e):
		_push(Protocol.PROP_WATER, [e.key, e.sap if Placed.is_cup(e) else e.water])


func _on_melt(e: Dictionary) -> void:
	if _near_thing(e):
		_push(Protocol.PROP_MELT, [e.key, e.melt])


## Listens to what thing `e` holds, if it stores; its key names it (not the record:
## an inventory holding a callable to a record that holds it would never be freed).
func _watch_chest(e: Dictionary) -> void:
	if e.items != null and not e.items.changed.is_connected(_chest_call(e)):
		e.items.changed.connect(_chest_call(e))


func _chest_call(e: Dictionary) -> Callable:
	return _on_chest.bind(e.key)


func _on_chest(key: Vector3i) -> void:
	var e: Dictionary = session.placed.by_key(key)
	if not e.is_empty() and e.items != null and _near_thing(e):
		_push(Protocol.CHEST, [key, Placed.told_items(e)])


func _on_born(a) -> void:
	_born.append(a)
	# One let out of the hand or born tame: whose it is is known by the next flush.
	_on_tame(a)
	# On joining the next flush names every animal there is (the server lets them in
	# with the first player): not twice. Over a socket each is named once near (_snap).
	if not _all and not send_world:
		_push(Protocol.ANIMAL, [a.id, a.kind, a.tint, a.pos])
		_mark_trail(a, 0)


## Wild animal `a` limps, or no more: over a socket only one the client knows is told of (_snap tells of the others as
## they come near); on joining the next flush tells of all.
func _on_limped(a) -> void:
	if _beasts.has(a.id) if send_world else not _all:
		_push(Protocol.LIMP, [a.id, a.limps])
	_mark_trail(a, 0)


## Tame animal `a` is another's, stays or follows, or is kept otherwise (Yard.changed), or its saddlebags hold something else
## (Riding.packed).
func _on_tame(a) -> void:
	_tames[a.id] = a
	if a.bags != null or _pack_told.has(a.id):
		_packs[a.id] = a


func _on_gone(a) -> void:
	_snapped.erase(a.id)
	_far_ones.erase(a.id)
	_tames.erase(a.id)
	_packs.erase(a.id)
	_pack_told.erase(a.id)
	if not send_world or _beasts.erase(a.id):
		_push(Protocol.ANIMAL_GONE, [a.id, true] if a.taken else [a.id])


func _on_stepped(a, at: Vector3, dir: Vector2, left: bool, size: float) -> void:
	# A footprint is drawn only on the chunks the player has, of an animal they are told of.
	if send_world and not _beasts.has(a.id) or _far(a, WorldData.chunk_key(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL)),
			Session.reach_for(who.view_half) + 1):
		return
	_push(Protocol.STEP, [a.id, at, dir, left, size])


func _on_skills() -> void:
	_skills = true


func _on_leveled(_id: String, _level: int) -> void:
	_skills = true
	_land_due = true
	_skills_now = true
