extends RefCounted
## A world being played (plan/architecture/server.md): the world, the rules of play over
## it and the characters in it, run by a tick. It takes what the rules need (the world,
## its generator, the clock, the rules, the things placed) and makes the rest: what the
## hands do to the world (WorldActions), the wind (Storms), lightning and forest fires
## (Wildfire) and the animals (Wildlife). A tick runs the clock, every character with their
## workshop, the animals around all the players and the wind and the fires around each of
## them in turn; the runner (src/server/
## runner.gd) calls the steps every frame or tick. It also orders the world made: the
## chunks within ZONE of each player are generated a step at a time within a budget
## (make_chunks), nearest first, and the chunks far from everyone are forgotten
## (forget_far); the client only meshes what is made (ChunkStreamer). It knows nothing
## of the network or the screen: tests run it alone.

const Clock := preload("res://src/shared/game/nature/clock.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Storms := preload("res://src/shared/game/nature/storms.gd")
const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")
const Meteorites := preload("res://src/shared/game/nature/meteorites.gd")
const Eclipses := preload("res://src/shared/game/nature/eclipses.gd")
const Camps := preload("res://src/shared/game/placed/camps.gd")
const Whales := preload("res://src/shared/game/nature/whales.gd")
const Wrecks := preload("res://src/shared/game/placed/wrecks.gd")
const Wildlife := preload("res://src/shared/game/beasts/wildlife.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Decay := preload("res://src/shared/game/placed/decay.gd")
const Fights := preload("res://src/shared/game/people/fights.gd")
const Guards := preload("res://src/shared/game/people/guards.gd")
const FightLog := preload("res://src/shared/game/people/fight_log.gd")
const Peace := preload("res://src/shared/game/people/peace.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const SprayBow := preload("res://src/shared/game/nature/spray_bow.gd")
const Ice := preload("res://src/shared/game/nature/ice.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Crews := preload("res://src/shared/game/hands/crews.gd")
const Trades := preload("res://src/shared/game/people/trades.gd")
const Duels := preload("res://src/shared/game/people/duels.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const CardGames := preload("res://src/shared/game/placed/card_games.gd")
const MusicBoxes := preload("res://src/shared/game/placed/music_boxes.gd")
const Thanks := preload("res://src/shared/game/people/thanks.gd")
const Errands := preload("res://src/shared/game/people/errands.gd")
const PlaceNames := preload("res://src/shared/game/people/place_names.gd")
const Carries := preload("res://src/shared/game/people/carries.gd")
const Zips := preload("res://src/shared/game/people/zips.gd")
const Riding := preload("res://src/shared/game/beasts/riding.gd")
const Hives := preload("res://src/shared/game/beasts/hives.gd")
const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")
const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const Taps := preload("res://src/shared/game/placed/taps.gd")
const Balls := preload("res://src/shared/game/placed/balls.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Gardens := preload("res://src/shared/game/beasts/gardens.gd")
const Cats := preload("res://src/shared/game/beasts/cats.gd")
const Companions := preload("res://src/shared/game/beasts/companions.gd")
const Rooting := preload("res://src/shared/game/beasts/rooting.gd")
const BeastWays := preload("res://src/shared/game/beasts/beast_ways.gd")
const Wasps := preload("res://src/shared/game/beasts/wasps.gd")
const Sacks := preload("res://src/shared/game/placed/sacks.gd")
const CardDeeds := preload("res://src/shared/game/player/card_deeds.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Gates := preload("res://src/shared/game/placed/gates.gd")
const Rooms := preload("res://src/shared/game/placed/rooms.gd")
const Sight := preload("res://src/shared/game/player/sight.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Currents := preload("res://src/shared/world/currents.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")

## The parts of world.json only a server writes and reads (ServerStore): the teams, the fights, the journal of who
## killed whom and each player's numbers in fights (FightLog, two parts) and the start (Peace). Single player leaves them
## in the file as a server saved them (WA-020).
const SERVER_PARTS := ["teams", "fights", "kills", "fighters", "start"]

## Seconds of one long frame the characters, workshops and lights catch up on at most: a
## slow phone's frame (5 FPS) counts in full, while a pause (the tab hidden, a freeze of
## seconds) does not starve or craft for all of it.
const CATCH_UP := 1.0
## Chunks within this many chunks of a player (their zone) are made, farther than any
## screen shows (a phone held sideways shows about three chunks each way, and the
## tallest mountains a few more to the south).
const ZONE := 5
## The most chunks a zone may reach for a large screen (a wide window on a computer
## shows more than ZONE; see reach_for): (2 * 10 + 1)² chunks a player at most.
const ZONE_MOST := 10
## How many times faster time goes while every player sleeps.
const SLEEP_SPEED := 12.0
## Chunks this close to a player are made with the near budget (make_chunks), so the
## ground they walk onto is there before the far chunks.
const NEAR := 4
## While the game is paused (its menu open, single player) the chunks are made this
## far, still within DROP, so less is left to make when the player walks on.
const PAUSE_ZONE := ZONE + 2
## How long a place a player asked to be made ready (Character.going) is made ready, ms:
## longer than the client waits for it (Trip.MOST_MS).
const GOING_MS := 40000
## Beyond this many chunks from every player the generator forgets chunks nobody
## changed. A chunk ZONE away needs the trees of the chunks round it, which must stay.
## A screen wider than a phone's moves it out with its zone (drop).
const DROP := ZONE + 4
## Seconds of a player's way ahead the chunks are made for first (see _next_needed):
## the rings of chunks to make go round where the player will be, not where it is.
const LOOK_AHEAD := 1.5
## How many chunks ahead that may be at most, each way.
const LEAD_MOST := 3
## Once everything round the zones is made, the chunks this many rings past a zone's
## edge on the side its player went last are made too (not drawn: no client meshes past
## its reach), so a walk on that way starts on land already made (optimization row 10,
## WORLD-8D). Within DROP with the terrain and trees they need.
const AHEAD := 1
## Chunks forgotten in one call of forget_far at most.
const DROPS_PER_CALL := 4
## Seconds between looks at the sacks of deaths (look_at_sacks).
const SACK_CHECK := 2.0
var _sack_wait := 0.0
## Spoiling and melting run once in SLOW_THINGS seconds with the game time gathered since,
## not every step; spoiling looks at the chests far from the players only now and then
## (Placed.step_spoil, GAME-10).
const SLOW_THINGS := 5.0
var _slow_wait := 0.0
var _slow_days := 0.0

## A sky lantern was let go: its flight as SkyLanterns.let_go gives it.
signal lantern_flew(flight: Array)

var world
## The layout of the land (WorldGen), for the biomes; null when any ground will do.
var gen
var clock: Clock
## The rules of play (Rules).
var rules
## The things placed on cells (Placed).
var placed
var actions: WorldActions
var storms: Storms
var wildfire: Wildfire
## The stones that fall from the sky: when, where, and their craters.
var meteorites := Meteorites.new()
var eclipses := Eclipses.new()
## The camps a traveller left, far out and once in a long while.
var camps := Camps.new()
## The sunken boats with a chest, as far out and as seldom.
var wrecks := Wrecks.new()
## The whales, the rarest meeting out at sea.
var whales := Whales.new()
var wildlife: Wildlife
## The fishing lines cast (Fishing).
var fishing := Fishing.new()
## The rainbows of waterfalls: the calm they give.
var spray_bow := SprayBow.new()
## The holes cut in the ice (Ice).
var ice := Ice.new()
## The teams of the world's players (Teams).
var teams := Teams.new()
## The land claimed (Territory).
var territory := Territory.new()
## Buildings outside the claims decaying where nobody comes (Decay).
var decay := Decay.new()
## The blueprint's ghost cells (Plans).
var plans := Plans.new()
## Players fighting players: protection of newcomers and the fights' tags (Fights).
var fights := Fights.new()
## The shields held up before the body (Guards).
var guards := Guards.new()
## Who killed whom and each player's numbers in fights, for the server's host (FightLog).
var fight_log := FightLog.new()
## The peaceful circle round the start of a server's world (Peace; none in single player).
var peace := Peace.new()
## What the players notice of the animals and plants around them, for their knowledge.
var notice := Notice.new()
## The players' music (Music): melodies playing, live notes, the rest by a fire.
var music := Music.new()
## Work in a group: who helps whom at which work (Crews).
var crews := Crews.new()
## Trades between two players (Trades, queue 2ж item 7).
var trades := Trades.new()
## Duels by consent between two players (Duels, queue 2ж item 8).
var duels := Duels.new()
## The rivals the server plays in duels (src/server/duel_bots.gd), null until one is called (Requests).
var duel_bots
## Players carried on the back of others (Carries).
var carries := Carries.new()
## The zip lines: ropes strung between posts and who rides them (Zips).
var zips := Zips.new()
## The thanks players say to each other for what they built.
var thanks := Thanks.new()
## What the teams, and players alone, need gathered and done.
var errands := Errands.new()
## The names players give to mountains, lakes and islands.
var place_names: PlaceNames
## Draughts and chess on the boards set down.
var board_games := BoardGames.new()
## Card games at the tables for them and round a pack of cards.
var card_games := CardGames.new()
## The music boxes on tables and shelves.
var music_boxes := MusicBoxes.new()
## Players on their own horses, and what those wear (Riding).
var riding := Riding.new()
## The beehives: swarms settling, combs filling, the bees stinging (Hives).
var hives := Hives.new()
## The cups hung on the trunks of rubber trees, the sap running into them (Taps).
var taps := Taps.new()
## The ivies on walls: cut, coming up by themselves on old houses (Ivy).
var ivy := Ivy.new()
## The little fruit trees in tubs: which of them are in a shut room (TubTrees).
var tub_trees := TubTrees.new()
## The drawings in chalk, charcoal and ochre on walls and floors (Drawings).
var drawings := Drawings.new()
## The balls: kicked by who walks into them, rolling, coming to rest (Balls).
var balls := Balls.new()
## The tame animals kept in the yards: their food, their water, what they give (Yard).
var yard := Yard.new()
## The tame birds that keep their owners company: what they bring, warn of, how they heal.
var companions := Companions.new()
var cats := Cats.new()
## The gardens and who settles in them.
var gardens := Gardens.new()
## The pigs that root the ground.
var rooting := Rooting.new()
## The ways the wild beasts came by, for the trails hunters read (BeastWays).
var ways := BeastWays.new()
## The wasps of the nests shaken off trees: flying at those near, stinging (Wasps).
var wasps := Wasps.new()
## The sacks of deaths lying where nobody gets to them, taken on to dry ground (Sacks).
var sacks := Sacks.new()
## What the players do that gives them parts of collectible cards (CardDeeds).
var deeds := CardDeeds.new()
## Which of the others a player sees in the dark (Sight): PlayerLink tells of no more.
var sight := Sight.new()
## The shut rooms people are in and the warmth they hold (Rooms).
var rooms := Rooms.new()
## Doors, wickets and gates shut behind the one who went through (Gates).
var gates := Gates.new()
## The characters playing (Character) and the workshop of each (Workshop), in one
## order; the animals see the characters as people.
var players: Array = []
var workshops: Array = []
var _wild := false
## Seconds until the animals on the players' screens are looked for again (step_wildlife).
const LOOK_EVERY := 0.1
var _look_wait := 0.0
## Seconds until the sea looks for a bottle to wash up again (SeaPost.step).
var _sea_post_wait := 0.0
## The generator job going on (WorldGen.Job), kept across calls of make_chunks.
var _gen_job: WorldGen.Job
## The terrain job the generator's worker thread is at (WorldGen.start with `away`), or one
## it finished that waits for the job going on to grow the neighbours' trees; null for none.
var _away_job: WorldGen.Job
## What _next_needed and its kin look for: any stage (the main thread makes all), the
## terrain the worker can start, or what the main thread can do beside the worker.
const NEED_ALL := 0
const NEED_AWAY := 1
const NEED_HERE := 2
## The chunks the zones were last worked out around (see _zones), the reach then, and
## whether every chunk within it was made: nothing to scan until a zone moves or a
## chunk is forgotten.
var _zones: Array[Vector2i] = []
var _zone_reach := 0
var _all_made := false
## The ways of the zones' players (see _ways) when everything was made: another way
## has its chunks ahead (AHEAD) to make.
var _made_ways := {}
## Each player's last place (cells x, z), when (msec) and its way ahead (cells), and the
## chunks ahead of each zone (zone → offset in chunks), see _update_leads.
var _motion := {}
var _leads := {}
## The way each zone's player went last (zone → a unit vector in chunks, x z), kept while
## it stands (see _update_leads, _way_score).
var _ways := {}
## The way (see _ways) is taken once the look ahead is this many cells, and taken again
## when it turns more than about 20° (the cosine).
const WAY_FROM := 4.0
const WAY_TURN := 0.94
## Chunks a client in this process waits for to draw its screen, the most wanted first
## (ChunkStreamer.wanted): made before the rings round the zones. With `wanted_only` only they are
## made: while the client's screen has a hole (the player outran the building), so the frame's time
## goes to the screen, not to the sides of the zone behind it, and in a browser, whose one thread
## makes the world and draws it too, while any of them is left (Main._budget_server).
var wanted: Array[Vector2i] = []
var wanted_only := false
## Chunks beyond DROP of every zone, listed when the zones move (see forget_far).
var _drop_queue: Array[Vector2i] = []
## Time spent generating, and on each kind of work since take_work last read it
## (usec by kind): "terrain", "saved", "trees", "shapes".
var gen_us := 0
var work_us := {}


func _init(w, g, c: Clock, r, p) -> void:
	world = w
	gen = g
	clock = c
	rules = r
	placed = p
	place_names = PlaceNames.new(g)
	clock.world = world
	clock.gen = gen
	# What was gathered belongs to the clock's spring (WorldData.spring, audit DATA-101).
	world.spring = clock.springs
	# A cell built keeps the day of the clock (WorldData.built: wear grows with its age).
	world.build_day = clock.day
	# The plants of the rare phenomena that run (the steppe in bloom) stand in the world from its first chunk on.
	clock.calendar.changed.connect(_on_phenomena)
	clock.look_at_calendar()
	_on_phenomena()
	placed.world = world
	placed.clock = clock
	territory.rules = rules
	territory.teams = teams
	territory.peace = peace
	peace.rules = rules
	peace.world = world
	placed.territory = territory
	placed.plans = plans
	placed.removed.connect(territory.thing_removed)
	rooms.world = world
	rooms.placed = placed
	gates.placed = placed
	for changed: Signal in [placed.added, placed.removed, placed.opened]:
		changed.connect(rooms.touched)
	placed.opened.connect(gates.swung)
	actions = WorldActions.new(world, clock, rules)
	actions.territory = territory
	fights.rules = rules
	fights.teams = teams
	fights.territory = territory
	fights.duels = duels
	fights.peace = peace
	fights.guards = guards
	guards.rules = rules
	fight_log.watch(fights, territory)
	duels.rules = rules
	carries.teams = teams
	carries.duels = duels
	errands.teams = teams
	errands.placed = placed
	errands.territory = territory
	teams.changed.connect(errands.on_teams)
	zips.placed = placed
	actions.zips = zips
	actions.fights = fights
	actions.people = players
	actions.plans = plans
	placed.burnt_down.connect(actions.leave_ashes)
	placed.melted.connect(actions.leave_melted)
	placed.drops_changed.connect(actions.drops_changed.emit)
	placed.worked.connect(_pay_makers)
	decay.world = world
	decay.rules = rules
	decay.territory = territory
	decay.actions = actions
	decay.placed = placed
	# The spring reset (bushes, twigs, cut grass) follows the seasons of this clock, the
	# server's; a client's copy only shows the season.
	clock.season_changed.connect(actions.on_season)
	storms = Storms.new(world, clock, actions)
	wildfire = Wildfire.new(world, clock, actions)
	wildfire.placed = placed
	actions.wildfire = wildfire
	wildlife = Wildlife.new()
	wildlife.world = world
	wildlife.gen = gen
	wildlife.clock = clock
	wildlife.placed = placed
	wildlife.rules = rules
	wildlife.guards = guards
	wildlife.people = players
	wildlife.rooms = rooms
	wildlife.spitted.connect(actions.spit)
	actions.wildlife = wildlife
	gates.wildlife = wildlife
	wildlife.drove_through.connect(gates.behind)
	actions.placed = placed
	# The birds that peck the ripe beds (ActionsFarm.bird_bed, peck).
	wildlife.farm = actions
	# The hulls that what swims keeps clear of.
	wildlife.vessels = actions.vessels
	# The bodies the beasts leave and eat reach the players like any thing on the ground.
	wildlife.bodies_changed.connect(_on_bodies_changed)
	actions.currents = Currents.new(gen) if gen != null else null
	wildlife.currents = actions.currents
	actions.gen = gen
	fishing.world = world
	fishing.wildlife = wildlife
	actions.fishing = fishing
	ice.world = world
	ice.clock = clock
	actions.ice = ice
	hives.world = world
	hives.placed = placed
	hives.clock = clock
	# The bees pollinate the beds and fruit trees round their hives (ActionsGather.pollen_at).
	actions.hives = hives
	taps.placed = placed
	taps.clock = clock
	board_games.placed = placed
	board_games.clock = clock
	placed.added.connect(board_games.note)
	card_games.placed = placed
	card_games.clock = clock
	card_games.players = players
	placed.added.connect(card_games.note)
	music_boxes.placed = placed
	music_boxes.music = music
	placed.added.connect(music_boxes.note)
	ivy.placed = placed
	ivy.clock = clock
	ivy.players = players
	placed.ivy = ivy
	tub_trees.placed = placed
	tub_trees.clock = clock
	tub_trees.rooms = rooms
	drawings.world = world
	drawings.placed = placed
	drawings.clock = clock
	drawings.territory = territory
	actions.cell_changed.connect(drawings.cell_changed)
	actions.cells_set.connect(drawings.cells_set)
	placed.cell_changed.connect(drawings.cell_changed)
	balls.world = world
	balls.placed = placed
	yard.world = world
	yard.placed = placed
	yard.clock = clock
	yard.wildlife = wildlife
	yard.actions = actions
	yard.drunk.connect(placed.water_changed.emit)
	yard.dropped.connect(actions.drops_changed.emit)
	wildlife.strewn.connect(actions.drops_changed.emit)
	wildlife.carried_off.connect(yard.lost)
	companions.world = world
	companions.clock = clock
	companions.wildlife = wildlife
	companions.yard = yard
	companions.dropped.connect(actions.drops_changed.emit)
	cats.world = world
	cats.clock = clock
	cats.wildlife = wildlife
	cats.yard = yard
	cats.placed = placed
	cats.farm = actions
	wildlife.nibbled.connect(cats.nibbled)
	wildlife.brought.connect(cats.brought)
	gardens.world = world
	gardens.clock = clock
	gardens.wildlife = wildlife
	gardens.players = players
	actions.gardens = gardens
	rooting.world = world
	rooting.clock = clock
	rooting.wildlife = wildlife
	rooting.actions = actions
	rooting.dropped.connect(actions.drops_changed.emit)
	wildlife.wounded.connect(companions.wounded)
	wildlife.barked.connect(companions.warned.emit)
	wildlife.laid.connect(actions.drops_changed.emit)
	wildlife.kept_otherwise.connect(yard.tell)
	actions.companions = companions
	actions.yard = yard
	riding.wildlife = wildlife
	riding.yard = yard
	riding.world = world
	riding.dropped.connect(actions.drops_changed.emit)
	actions.riding = riding
	ways.wildlife = wildlife
	wildlife.stepped.connect(ways.stepped)
	wildlife.gone.connect(ways.forget)
	wildlife.limped.connect(ways.limped)
	actions.shaken_off.connect(wasps.stir)
	sacks.world = world
	sacks.placed = placed
	sacks.players = players
	sacks.drops_changed.connect(actions.drops_changed.emit)
	sight.world = world
	sight.clock = clock
	sight.placed = placed
	sight.wildfire = wildfire
	sight.teams = teams
	sight.duels = duels
	sight.players = players
	actions.attacked.connect(sight.reveal)
	meteorites.setup(self)
	eclipses.setup(self)
	camps.setup(self)
	wrecks.setup(self)
	whales.setup(self)
	whales.laid.connect(actions.drops_changed.emit)
	# The animals and plants met go into the knowledge of the one who met them.
	actions.met.connect(_on_met)
	wildlife.bit.connect(_on_bit)
	# What the players do gives them parts of collectible cards.
	actions.did.connect(_on_did)
	trades.swapped.connect(_on_swapped)
	duels.fought.connect(_on_duel_fought)
	crews.helped.connect(_on_helped)
	plans.ready_laid.connect(deeds.laid)
	plans.changed.connect(_on_plans_changed)



## world.json as this session writes it, the one save code of single player and the server
## (audit GAME-3/UI-1/DATA-5; docs/systems/saving.md): the world (`info`: its "seed",
## WorldGen "settings" and bundles "mods"; `created` as the save read had it, "" for now;
## seconds `played` over all runs), the bundles known, the numberings of its chunks, the
## clock, the things placed, the land, the plans, the tamed animals, the boats, the holes
## in the ice, the decay, nature's light layer (WorldData.lights_to_list), what fell from the sky (Meteorites.to_saved) and the
## start (WorldGen.take_start); on a server (`server`) also SERVER_PARTS. A caller adds only
## its own keys (the server's next player's number). Without `with_placed` the things
## placed are left out, for a caller that writes them itself (ServerStore keeps the text
## of each thing unchanged since its last save, audit NET-4).
func to_saved(info: Dictionary, created: String, played: float, server: bool, with_placed := true) -> Dictionary:
	var now := Time.get_datetime_string_from_system()
	var out := {
		"format": WorldStore.FORMAT,
		"seed": info.seed,
		"settings": info.settings,
		"mods": info.mods,
		"known": Mods.all(),
		"content": WorldStore.CONTENT,
		"materials": Array(Mat.IDS),
		"numberings": gen.numberings,
		"levels": world.size_y,
		"created": created if created != "" else now,
		"saved": now,
		"played": played,
		"sky": clock.to_dict(),
		"territory": territory.to_dict(),
		"plans": plans.to_list(),
		"tame": wildlife.tamed_list(),
		"herds": wildlife.herds_to_dict(),
		"vessels": actions.vessels.to_list(),
		"ice_holes": ice.to_saved(),
		"buried": Treasure.to_saved(world),
		"sea_post": SeaPost.to_saved(world),
		"sky_post": SkyLanterns.to_saved(world),
		"thanks": thanks.to_saved(),
		"errands": errands.to_saved(),
		"chips_owed": card_games.to_saved(),
		"place_names": place_names.to_saved(),
		"decay": decay.to_dict(),
		"nature": world.lights_to_list(clock.now()),
		"meteorites": meteorites.to_saved(),
		"eclipses": eclipses.to_saved(),
		"camps": camps.to_saved(),
		"whales": whales.to_saved(),
		"wrecks": wrecks.to_saved(),
		"ivy": ivy.to_saved(),
		"gardens": gardens.to_saved(),
		"drawings": drawings.to_saved(),
	}
	var start: Array = gen.start_to_saved()
	if not start.is_empty():
		out.spawn = start
	if with_placed:
		out.placed = placed.to_list()
	if server:
		out.teams = teams.to_dict()
		out.fights = fights.to_dict()
		out.kills = fight_log.deaths_to_list()
		out.fighters = fight_log.counts_to_dict()
		if not peace.spots.is_empty():
			out.start = [peace.spots[0].x, peace.spots[0].y]
	return out


## Puts the clock and season of world.json `meta` (to_saved: "sky") into `clock`, before a
## session is made over it, so the chunks made first already show the saved season.
static func read_clock(c: Clock, meta: Dictionary) -> void:
	if meta.get("sky") is Dictionary:
		c.from_dict(meta.sky)


## Puts back what world.json `meta` holds (to_saved; {} for a new world) but the clock
## (read_clock), in the order the parts need: the teams, the fights (on a server, `server`)
## and the land before the things, since a thing taken away tells the land
## (placed.removed, _init); the decay needs the world (set by _init). A world with no
## things saved gets the camp of the start next to `camp_at` (Placed.start_camp, unless its
## maker says it starts none, BenchLand.starts_camp, or `camp_at` is INF: a move brings the player's own, Moving), and what its maker's plan sets down
## (the test world's camp, TestGround.plan_things). `meta` is of the format of now
## (SaveMigrations.world made an older one so). A new world whose maker says it does not
## decay (DemoLand.decays) has the decay off. `own`: the number of the one whose world it is (OwnPlayer), whose the
## animals of a maker's plan are.
func from_saved(meta: Dictionary, camp_at: Vector3, server: bool, own := 0) -> void:
	if meta.get("teams") is Dictionary:
		# One going on alone in a world of a server's works on their team's land as there; what is saved of the
		# teams is the server's to change (to_saved).
		teams.from_dict(meta.teams)
	if server and meta.get("fights") is Dictionary:
		fights.from_dict(meta.fights)
	if server:
		fight_log.from_saved(meta.get("kills"), meta.get("fighters"))
	if meta.get("territory") is Dictionary:
		territory.from_dict(meta.territory)
	if meta.get("plans") is Array:
		plans.from_list(meta.plans)
	if meta.get("tame") is Array:
		wildlife.add_tamed(meta.tame)
	if meta.get("herds") is Dictionary:
		wildlife.herds_from_dict(meta.herds)
	if meta.get("vessels") is Array:
		actions.vessels.from_list(meta.vessels)
	if meta.get("ice_holes") is Array:
		ice.from_saved(meta.ice_holes)
	Treasure.from_saved(world, meta.get("buried"))
	SeaPost.from_saved(world, meta.get("sea_post"))
	SkyLanterns.from_saved(world, meta.get("sky_post"))
	thanks.from_saved(meta.get("thanks"))
	errands.from_saved(meta.get("errands"))
	card_games.from_saved(meta.get("chips_owed"))
	place_names.from_saved(meta.get("place_names"))
	meteorites.from_saved(meta.get("meteorites"))
	eclipses.from_saved(meta.get("eclipses"))
	camps.from_saved(meta.get("camps"))
	wrecks.from_saved(meta.get("wrecks"))
	whales.from_saved(meta.get("whales"))
	ivy.from_saved(meta.get("ivy"))
	gardens.from_saved(meta.get("gardens"))
	drawings.from_saved(meta.get("drawings"))
	world.lights_from_list(meta.get("nature"))
	if meta.get("decay") is Dictionary:
		decay.from_dict(meta.decay)
	elif gen != null and gen.has_method("decays") and not gen.decays():
		# A world built to be looked at (the demo world's town) does not fall into ruin.
		decay.on = false
	if meta.get("placed") is Array:
		placed.from_list(still_set(meta.placed, gen))
	else:
		# The benchmark's world has none: its campfire would burn in the cases of the meadow.
		if camp_at.is_finite() and not (gen != null and gen.has_method("starts_camp") and not gen.starts_camp()):
			placed.start_camp(camp_at)
		if gen != null and gen.has_method("plan_things"):
			for t: Array in gen.plan_things():
				placed.put_plan(t)
		if gen != null and gen.has_method("plan_animals"):
			var beasts: Array = gen.plan_animals()
			for a: Dictionary in beasts:
				a.owner = own
			wildlife.add_tamed(beasts)
	if server and camp_at.is_finite():
		var kept: Variant = start_kept(meta)
		_set_start(kept if kept is Vector2 else Vector2(camp_at.x, camp_at.z) / WorldData.CELL)


## The start of a server's world as its save `meta` keeps it: the column (x, z in cells) newcomers come in at, null
## when it has none. Kept, since the spawn is looked for anew at every start of the server (WorldGen.find_spawn)
## and moves off ground built over.
static func start_kept(meta: Dictionary) -> Variant:
	var kept: Variant = meta.get("start")
	if kept is Array and kept.size() == 2 and kept.all(func(v: Variant) -> bool: return v is float or v is int):
		return Vector2(kept[0], kept[1])
	return null


## The peaceful circle goes round column `at` and its kept land round the things of the camp too (Peace.spots).
func _set_start(at: Vector2) -> void:
	var spots: Array[Vector2] = [at]
	for e: Dictionary in placed.camp_things(at):
		spots.append(Peace.spot_of(e))
	peace.spots = spots


## Saved things `list` of the world of generator `gen` without the stairs its plan had as things before it laid them as
## blocks (`old_stairs`: the demo and test worlds), which would stand in the steps now. Those of a chunk the player
## changed stay, its cells are the save's, and so does what a player set down (`by`).
static func still_set(list: Array, gen) -> Array:
	if gen == null or not gen.has_method("old_stairs"):
		return list
	var old: Array = gen.old_stairs()
	return list.filter(func(d: Variant) -> bool:
		if not d is Dictionary or Items.canon(str(d.get("item", ""))) != old[0] or d.has("by") or not d.get("cell") is Array \
				or d.cell.size() != 3:
			return true
		var at := Vector2i(int(d.cell[0]), int(d.cell[2]))
		return not old[1].has(at) or gen.saved != null and gen.saved.has_chunk(WorldData.chunk_key(at.x, at.y)))


## Brings `who` (Character) into the world with their `workshop` (Workshop).
func add_player(who, workshop) -> void:
	who.world = world
	who.clock = clock
	who.placed = placed
	who.rooms = rooms
	who.wildfire = wildfire
	who.rules = rules
	players.append(who)
	workshops.append(workshop)
	deeds.join(who, workshop)


## The player of number `id`, null for none here.
func person(id: int):
	for who in players:
		if who.get("id") == id:
			return who
	return null


func remove_player(who) -> void:
	var i := players.find(who)
	fishing.lines.erase(who)
	actions.let_net_go(who)
	_motion.erase(who)
	actions.forget_player(who)
	plans.forget_player(who)
	crews.forget(who)
	trades.forget(who, players)
	duels.forget(who, players)
	carries.forget(who, players)
	zips.forget(who)
	riding.forget(who)
	place_names.left(who)
	sight.forget(who)
	deeds.leave(who, workshops[i] if i >= 0 else null)
	if i >= 0:
		notice.forget(workshops[i].knowledge)
		players.remove_at(i)
		workshops.remove_at(i)


## The session ends (the game closes or leaves the world, a server stops or swaps its world):
## the players are let go. A character holds parts of the session (Wildfire, whose actions see
## the same players as people), a cycle of references nothing would free.
func close() -> void:
	if duel_bots != null:
		duel_bots.close()
		duel_bots = null
	for i in players.size():
		deeds.leave(players[i], workshops[i])
	players.clear()
	workshops.clear()
	# It holds the actions in turn.
	actions.wildfire = null
	zips.placed = null


## How many times faster time goes now: SLEEP_SPEED while every living player sleeps
## (the night goes by), else 1. The runner scales the tick by it.
func sleep_speed() -> float:
	var any := false
	for who in players:
		if who.is_dead():
			continue
		if not who.vitals.asleep:
			return 1.0
		any = true
	return SLEEP_SPEED if any else 1.0


## Who sleeps among the living players: [asleep, all, [names of those awake]] (a player
## without a name gives ""), for the sleeper's screen (Protocol.SLEEPERS).
func sleepers() -> Array:
	var asleep := 0
	var all := 0
	var awake := []
	for who in players:
		if who.is_dead():
			continue
		all += 1
		if who.vitals.asleep:
			asleep += 1
		else:
			var n: Variant = who.get("player_name")
			awake.append(n if n is String else "")
	return [asleep, all, awake]


## Lets the animals come into the world around the players (Wildlife.start); they step
## from then on.
func start_wildlife(seed_value: int) -> void:
	wildlife.start(seed_value)
	wildlife.find_bodies()
	_wild = true


## One of the people met an animal or a plant (WorldActions.met).
func _on_met(who, kind: String, id: String, fact: String) -> void:
	notice.met(self, who, kind, id, fact)
	deeds.met(who, kind, id, fact)


## An animal bit one of the people (Wildlife.bit).
func _on_bit(a, who) -> void:
	notice.met(self, who, "creatures", a.kind, "bit")
	deeds.met(who, "creatures", a.kind, "bit")


## One of the people did a thing worth parts of a card (WorldActions.did).
func _on_did(who, deed: String, id: String) -> void:
	deeds.deed(who, deed, id)


## Two players traded (Trades.swapped).
func _on_swapped(ids: Array) -> void:
	for id: int in ids:
		deeds.deed(person(id), "trade")


## Player `id` fought a duel to its end (Duels.fought): a deed, won or lost.
func _on_duel_fought(id: int) -> void:
	deeds.deed(person(id), "duel")


## Player `id` helped at another's work (Crews.helped).
func _on_helped(id: int, _kind: String, _seconds: float, _at: Vector3) -> void:
	deeds.deed(person(id), "crew")


## Ghost cells `cells` changed (Plans.changed): with no item of theirs they were built or rubbed out.
func _on_plans_changed(cells: Array, item: String) -> void:
	if item == "":
		deeds.built(cells, self)


## A body of a beast was left, gnawed or eaten (Wildlife.bodies_changed).
func _on_bodies_changed(key: Vector2i) -> void:
	actions.drops_changed.emit(key)


## The mods' data read anew (a hot reload, Mods.rescan): what the rules worked out of it
## once is worked out again.
func reread() -> void:
	placed.read_footprints(true)
	if wildlife != null:
		wildlife.reread()


## One tick of the world, `delta` seconds, every step in order.
func tick(delta: float) -> void:
	step_clock(delta)
	step_players(delta)
	step_things(delta)
	step_wildlife(delta)
	step_storms(delta)
	step_fires(delta)


## Time and the world's one weather (a desert feels its own: Clock.felt).
func step_clock(delta: float) -> void:
	clock.step(delta)
	RainFront.step(clock, delta, players)
	world.build_day = clock.day
	placed.grow_hedges()


## A rare phenomenon began or ended (Calendar): the plants it brings grow, or are gone (Grass._bloom).
func _on_phenomena() -> void:
	world.phenomena = clock.calendar.planted()


## Every character's state, what gives way under their feet (WorldActions.tread), the webs they walk through (brush_webs) and
## their workshop's queue (not while dead); the sack of one who died now is looked after at once
## (Sacks.fell). The seconds the world has run are counted here, with nobody in it too (Clock.ran): those the
## hands get, for the queues of those away.
func step_players(delta: float) -> void:
	var d := minf(delta, CATCH_UP)
	clock.ran += d
	for i in players.size():
		var lived: bool = not players[i].is_dead()
		players[i].update(d)
		if lived and players[i].is_dead():
			sacks.fell(players[i])
			fight_log.fell(players[i])
		actions.tread(players[i])
		placed.walk_open(players[i])
		actions.brush_webs(players[i])
		if not players[i].is_dead():
			workshops[i].update(d)
	gates.step(players, d)
	spray_bow.step(d, players, world, clock)
	territory.step_walk(players)
	guards.step(players)
	fights.step(d, players)
	balls.step(d, players)
	music.step(players, Time.get_ticks_msec() / 1000.0, placed)
	crews.step(players, workshops, placed, Time.get_ticks_msec() / 1000.0, d)
	trades.step(players, Time.get_ticks_msec() / 1000.0)
	if duel_bots != null:
		duel_bots.step(d)
	duels.step(players, Time.get_ticks_msec() / 1000.0)
	zips.step(players, delta)
	carries.step(players, Time.get_ticks_msec() / 1000.0)
	riding.step(players, d)
	place_names.step(delta, players, world)


## The lights set down and the campfires burn, the rain falling on the fires (Placed.step), the rooms warm and cool (Rooms.step);
## the beds get wet and dry, their crops grow (WorldActions.step_fields: those near the
## players every time, the far ones now and then, GAME-10); nature grows
## back once a year, a row of a chunk at a time (WorldActions.step_nature), and spring's
## reset clears a few chunks a step (WorldActions.step_spring); the tame
## herds have their young (WorldActions.step_herds), so do the fish of the ponds (step_ponds), and the baited traps catch
## (WorldActions.step_traps), the hives fill with honey (Hives.step), the cups on rubber trees with sap (Taps.step), an ivy comes up on an old wall (Ivy.step), the trees in tubs come home or go out (TubTrees.step), the rain washes the drawings off the walls (Drawings.step), the kept animals eat, drink, give, brood and sleep (Yard.step), the tame ravens bring things and warn of beasts (Companions.step), the mice come to the food by night and the cats that hid come home (Cats.step), beasts settle in the gardens (Gardens.step), the pigs root the ground (Rooting.step), the wasps of a nest shaken off a tree chase and sting (Wasps.step); a rider whose vessel no longer
## floats is put ashore and the rivers carry the bodies and the things in them
## (WorldActions.step_boats, Currents);
## the fishing lines in the water (Fishing.step), the holes in the ice and the thin ice under the players (Ice.step, step_thin); the sacks of deaths are gone after
## Character.SACK_DAYS, those nobody gets to go to dry ground (look_at_sacks); the buildings nobody tends
## decay (Decay.step); what is round the players is looked at for the cards it gives parts of (CardDeeds.step).
func step_things(delta: float) -> void:
	var d := minf(delta, CATCH_UP)
	var rain: float = clock.WEATHERS[clock.weather].get("rain", 0.0)
	placed.step(d, rain, clock.storm_wind)
	rooms.step(d)
	actions.step_fields(delta, clock.rain, players)
	actions.step_nature(d)
	actions.step_spring()
	actions.step_herds(d)
	actions.step_ponds(d)
	actions.step_traps(d)
	hives.step(d)
	taps.step(d)
	ivy.step(d)
	tub_trees.step(d)
	board_games.step(Time.get_ticks_msec() / 1000.0)
	card_games.step(Time.get_ticks_msec() / 1000.0)
	music_boxes.step(Time.get_ticks_msec() / 1000.0)
	drawings.step(d)
	errands.step(d, players)
	yard.step(d)
	companions.step(d)
	cats.step(d)
	gardens.step(d)
	rooting.step(d)
	wasps.step(d, players)
	actions.step_boats(d, players)
	fishing.step(d)
	ice.step(d)
	ice.step_thin(d, players)
	territory.step(clock.days(d), players, d, placed)
	decay.step(clock.days(d), players, d)
	placed.step_quick(clock.days(d), d, players)
	_slow_wait += d
	_slow_days += clock.days(d)
	if _slow_wait >= SLOW_THINGS:
		placed.step_spoil(_slow_days, clock.season == clock.WINTER, _slow_wait, players)
		actions.vessels.spoil(_slow_days, clock.season == clock.WINTER)
		riding.spoil(_slow_days, clock.season == clock.WINTER)
		placed.melt(_slow_days, clock)
		placed.wilt(clock.now())
		_slow_wait = 0.0
		_slow_days = 0.0
	deeds.step(d, self)
	_sack_wait -= d
	if _sack_wait <= 0.0:
		_sack_wait = SACK_CHECK
		look_at_sacks()


## Those who laid the works done in station `e` in get their points for them and are told (StationLoads.reward), the ones
## here and alive; the others when they are (Placed.worked is said again).
func _pay_makers(e: Dictionary) -> void:
	var owed := []
	for f: Array in e.items.finished:
		var k := players.find_custom(func(who) -> bool: return StationLoads.number_of(who) in [f[0], -1] and not who.is_dead())
		if k >= 0:
			StationLoads.reward(workshops[k], f[1], f[2])
		else:
			owed.append(f)
	e.items.paid(owed)


## The sacks of deaths whose time is up are gone, a cross where each lay (Placed.put_grave); the others are
## looked at for whether one gets to them (Sacks).
func look_at_sacks() -> void:
	var lying := []
	for gone: Array in actions.expire_sacks(clock.now(), players, lying):
		placed.put_grave(gone[0], gone[1], players, gone[2])
	sacks.look_round(lying)


## The animals: those on a player's screen move every step, the rest now and then
## (Wildlife.look_from, done every LOOK_EVERY seconds: it goes through every animal), and the ways in the yards are looked
## for (Yard.look_for_ways); one a net or a leister on its way reaches is taken (here and not with the things, which are
## stepped twice a second: it is taken as it is seen to be); the ways the wild ones came by before a hunter was near are
## made up a few points at a time (BeastWays.step); the players notice those and the plants near them (Notice.step: once a
## second each, the herbs a few columns a step).
func step_wildlife(delta: float) -> void:
	if _wild:
		_look_wait -= delta
		if _look_wait <= 0.0:
			_look_wait = LOOK_EVERY
			var around: Array = []
			for who in players:
				around.append([who.position, who.view_right, who.view_half])
			wildlife.look_from(around)
		wildlife.update(delta)
		yard.look_for_ways()
		actions.step_nets(delta)
		actions.step_thrusts(delta)
		actions.step_casts(delta)
		ways.step()
		notice.step(delta, self)


## The wind around the players, one of them a tick (Storms.step_around), the bottles players sent by sea
## washed up in a storm now and then (SeaPost.step), the sky lanterns with notes come down (SkyLanterns.step), and what falls from the sky (Meteorites.step)
## and the eclipses (Eclipses.step), and the camp a traveller left, laid once in a long while far out (Camps.step), and the
## sunken boat (Wrecks.step), and the whales (Whales.step).
func step_storms(delta: float) -> void:
	meteorites.step(delta)
	eclipses.step(delta)
	camps.step(delta)
	wrecks.step(delta)
	whales.step(delta)
	var around: Array = []
	for who in players:
		around.append(who.position)
	storms.step_around(delta, around)
	_sea_post_wait -= delta
	if _sea_post_wait <= 0.0:
		_sea_post_wait = SeaPost.LOOK_EVERY
		SeaPost.step(world, clock, players, actions)
		SkyLanterns.step(world, clock, actions)


## What the burning shots set alight as they come down, lightning and the forest fires round the players
## (Wildfire.step_around).
func step_fires(delta: float) -> void:
	actions.step_shots(delta)
	var around: Array = []
	for who in players:
		around.append(who.position)
	wildfire.step_around(delta, around)


## What the animals pushed `who` by since the last call (Wildlife.pushes), in world
## units; nothing for one who is not playing. Taken once: the next call gives nothing
## until the animals step again.
func push_on(who) -> Vector3:
	var i := players.find(who)
	if i < 0 or i >= wildlife.pushes.size():
		return Vector3.ZERO
	var push: Vector3 = wildlife.pushes[i]
	wildlife.pushes[i] = Vector3.ZERO
	return push


# --- The world made around the players ------------------------------------------


## The chunks a screen of half extents `half` (world units, Character.view_half) needs
## made and drawn around the player: the screen's half diagonal and a chunk more, at
## least `least` (ZONE: a phone's screen and the tallest mountains south of it; a phone's
## client builds its meshes from 4, ChunkStreamer.PHONE_REACH), at most ZONE_MOST.
static func reach_for(half: Vector2, least := ZONE) -> int:
	if not half.is_finite():
		return least
	var chunk := WorldData.CHUNK * WorldData.CELL
	return clampi(ceili(half.length() / chunk) + 1, least, ZONE_MOST)


## How far the zones reach: as far as the largest screen of the players needs.
func reach() -> int:
	var r := ZONE
	for who in players:
		r = maxi(r, reach_for(who.view_half))
	return r


## Beyond this many chunks from every zone the generator forgets chunks (DROP for the
## largest screen).
func drop() -> int:
	return reach() + DROP - ZONE


## The chunks the world is made around: each player's, the first respawn point of
## one lying dead, so coming back there lands in a world already made (the place of
## death stays too), and where a player is about to go (Character.going).
func zones() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for who in players:
		var at: Vector3 = who.position
		_add_zone(out, at)
		if who.is_dead():
			var points: Array = who.respawn_points()
			if not points.is_empty():
				_add_zone(out, points[0][1])
		var going := going_of(who)
		if going.is_finite():
			_add_zone(out, going)
	return out


## Where `who` is about to go (Character.going) while it is still asked for, else INF.
static func going_of(who) -> Vector3:
	var at: Vector3 = who.going
	if at.is_finite() and Time.get_ticks_msec() - int(who.going_ms) < GOING_MS:
		return at
	return Vector3.INF


func _add_zone(out: Array[Vector2i], at: Vector3) -> void:
	var key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	if not out.has(key):
		out.append(key)


## Takes note of where the zones are now: a move lists the chunks to forget and
## makes make_chunks look again.
func _look(reach: int) -> void:
	var now := zones()
	if now == _zones and reach == _zone_reach:
		return
	_zones = now
	_zone_reach = reach
	_all_made = false
	_drop_queue.clear()
	if gen == null:
		return
	for key: Vector2i in gen.stages:
		if _distance(key) > drop():
			_drop_queue.append(key)


## Follows each living player's way: where it will be in LOOK_AHEAD seconds, in
## chunks from its own (at most LEAD_MOST each way), half of it, so the chunks
## between come first too; a jump of more than a chunk (a teleport) starts over.
func _update_leads() -> void:
	_leads.clear()
	_ways.clear()
	var now := Time.get_ticks_msec()
	for who in players:
		if who.is_dead():
			continue
		var at := Vector2(who.position.x, who.position.z) / WorldData.CELL
		var m: Array = _motion.get(who, [at, now, Vector2.ZERO, Vector2.ZERO])
		var dt := (now - int(m[1])) / 1000.0
		var ahead: Vector2 = m[2]
		if dt > 1.0 or at.distance_to(m[0]) > WorldData.CHUNK:
			ahead = Vector2.ZERO
		elif dt > 0.0:
			ahead = ahead.lerp((at - m[0]) / dt * LOOK_AHEAD, 1.0 - exp(-dt * 4.0))
		var way: Vector2 = m[3] if m.size() > 3 else Vector2.ZERO
		if ahead.length() > WAY_FROM and (way == Vector2.ZERO or ahead.normalized().dot(way) < WAY_TURN):
			way = ahead.normalized()
		_motion[who] = [at, now, ahead, way]
		var z := WorldData.chunk_key(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
		if way != Vector2.ZERO:
			_ways[z] = way
		var lead := Vector2i((ahead * 0.5 / WorldData.CHUNK).round()).clampi(-LEAD_MOST, LEAD_MOST)
		if lead != Vector2i.ZERO:
			_leads[z] = lead


## Chunks from `key` to the nearest zone (Chebyshev); far when there is none.
func _distance(key: Vector2i) -> int:
	var best := 1 << 30
	for z in _zones:
		best = mini(best, maxi(absi(key.x - z.x), absi(key.y - z.y)))
	return best


## The zone (a player's chunk) nearest to chunk `key`.
func _nearest_zone(key: Vector2i) -> Vector2i:
	var best := key
	var best_d := 1 << 30
	for z in _zones:
		var d := maxi(absi(key.x - z.x), absi(key.y - z.y))
		if d < best_d:
			best_d = d
			best = z
	return best


## The next stage some chunk within `reach` of a zone needs ([chunk, stage], see
## WorldGen.needed), the chunk not SHAPED first in the order of _way_score (user
## 2026-11-15: from the player outwards, along its way first, then the rows beside it;
## the map shows the land coming in the same order), then the terrain and trees of the
## chunks round the zone's edge, ring by ring from the player, those along its way
## first; empty when the zones are made.
func _next_needed(reach: int, kind := NEED_ALL) -> Array:
	if _all_made or gen == null:
		return []
	var best_need := []
	var best := Vector2i.ZERO
	var best_z := Vector2i.ZERO
	var best_d := INF
	for z in _zones:
		var dir: Vector2 = _ways.get(z, Vector2.ZERO)
		for dz in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var key := Vector2i(z.x + dx, z.y + dz)
				if gen.stage_of(key) >= WorldGen.SHAPED:
					continue
				var d := _way_score(Vector2(dx, dz), dir)
				if d < best_d:
					if kind != NEED_ALL:
						# The first in the order with something that can start now.
						var need := _need(key, z, kind)
						if need.is_empty():
							continue
						best_need = need
					best_d = d
					best = key
					best_z = z
	if best_d < INF:
		return gen.needed(best, best_z) if kind == NEED_ALL else best_need
	var ready := 0 if kind == NEED_ALL else (WorldGen.READY_AWAY if kind == NEED_AWAY else WorldGen.READY_HERE)
	for z in _zones:
		# The rings round the zone's edge, of each the chunks nearest to a point far
		# along the player's way first (WorldGen.missing).
		var aim := z + Vector2i((Vector2(_ways.get(z, Vector2.ZERO)) * 4.0 * reach).round())
		var m: Variant = gen.missing(z, reach + 1, WorldGen.TERRAIN, aim, ready)
		if m != null:
			return [m, WorldGen.TERRAIN]
		if kind == NEED_AWAY:
			continue
		m = gen.missing(z, reach + 1, WorldGen.PLANTED, aim, ready)
		if m != null:
			return [m, WorldGen.PLANTED]
	var ahead := _ahead_needed(reach, kind)
	if not ahead.is_empty():
		return ahead
	if kind == NEED_ALL:
		_all_made = true
		_made_ways = _ways.duplicate()
	return []


## What chunk `key` needs next of `kind` (see NEED_ALL), `toward` the zone it is made for.
func _need(key: Vector2i, toward: Vector2i, kind: int) -> Array:
	if kind == NEED_ALL:
		return gen.needed(key, toward)
	if kind == NEED_HERE:
		return gen.work(key, toward)
	var m: Variant = gen.missing(key, 1, WorldGen.TERRAIN, toward, WorldGen.READY_AWAY)
	return [] if m == null else [m, WorldGen.TERRAIN]


## The next stage a chunk AHEAD rings past the edge of a zone needs, on the side its
## player went last (the chunks whose offset along the way is at least `reach`), along
## the way first (_way_score); empty when they are made or no player went anywhere.
func _ahead_needed(reach: int, kind := NEED_ALL) -> Array:
	var far := reach + AHEAD
	# What they need round them must stay (DROP): not past a paused game's zone.
	if far + 2 > drop():
		return []
	for z in _zones:
		var dir: Vector2 = _ways.get(z, Vector2.ZERO)
		if dir == Vector2.ZERO:
			continue
		var best := Vector2i.ZERO
		var best_d := INF
		var best_need := []
		for dz in range(-far, far + 1):
			for dx in range(-far, far + 1):
				if maxi(absi(dx), absi(dz)) != far or Vector2(dx, dz).dot(dir) < reach:
					continue
				var key := Vector2i(z.x + dx, z.y + dz)
				if gen.stage_of(key) >= WorldGen.SHAPED:
					continue
				var d := _way_score(Vector2(dx, dz), dir)
				if d < best_d:
					if kind != NEED_ALL:
						var need := _need(key, z, kind)
						if need.is_empty():
							continue
						best_need = need
					best_d = d
					best = key
		if best_d < INF:
			return gen.needed(best, z) if kind == NEED_ALL else best_need
	return []


## Where a chunk `d` chunks from a player's comes in the order of making (lower first),
## the player going `dir` (a unit vector, zero when it has not moved): the row along the
## way first, from the player's chunk onwards, ahead before behind, then the rows
## beside it, one further each time; with no way, ring by ring, nearest first (as
## ChunkStreamer._way_score).
static func _way_score(d: Vector2, dir: Vector2) -> float:
	if dir == Vector2.ZERO:
		return maxf(absf(d.x), absf(d.y)) * 1000.0 + d.length()
	var across := floorf(absf(d.cross(dir)) + 0.5)
	var along := d.dot(dir)
	return across * 1000.0 + (along if along >= 0.0 else 0.5 - along)


## The next stage the first wanted chunk within `reach` of a zone needs (see `wanted`),
## empty when they have all they need.
func _wanted_needed(reach: int, kind := NEED_ALL) -> Array:
	if gen == null:
		return []
	for key in wanted:
		if _distance(key) <= reach:
			var need: Array = _need(key, _nearest_zone(key), kind)
			if not need.is_empty():
				return need
	return []


## Generates the chunks within `reach` of the zones a step at a time: `near_us`
## microseconds when the chunk being made is within NEAR of a zone, else `far_us`.
## At least one step is taken, so a job always ends; none with `near_us` below zero (the benchmark
## holds the world as it is, ChunkStreamer.hold). Returns the time spent.
func make_chunks(near_us: int, far_us: int, reach := ZONE) -> int:
	if near_us < 0:
		return 0
	var t0 := Time.get_ticks_usec()
	_look(reach)
	_update_leads()
	if _all_made and _ways != _made_ways:
		_all_made = false
	var worked := false
	# Where the generator has a worker thread (WorldGen.threads) the terrain of new chunks is
	# made there, ahead, and the frame's time goes to the trees and the shapes.
	var apart: bool = gen != null and gen.threads
	if not apart and _away_job != null:
		# The worker was switched off (the benchmark) with a task away: taken now.
		_finish_away()
	var kind := NEED_HERE if apart else NEED_ALL
	while true:
		if apart:
			_tend_away(reach)
		if _gen_job == null:
			var need := _wanted_needed(reach, kind)
			if need.is_empty() and wanted_only:
				break
			if need.is_empty():
				need = _next_needed(reach, kind)
			if need.is_empty():
				if apart and _away_job == null and not _all_made:
					# Nothing here, nothing for the worker: all is made.
					_all_made = true
					_made_ways = _ways.duplicate()
				break
			if Journal.trace_sink.is_valid():
				Journal.trace("server: make chunk %s to stage %d" % [need[0], need[1]])
			_gen_job = gen.start(need[0], need[1])
			if _gen_job == null:
				break
		# What a client's screen waits for (wanted_only: a chunk on it has no ground) takes the
		# near budget however far the neighbours it needs lie: at the far budget the ring
		# round a screen of new land took seconds after a teleport (2026-11-16).
		var budget := near_us if wanted_only or _distance(_gen_job.key) <= NEAR else far_us
		var tg := Time.get_ticks_usec()
		var done := false
		while not done and (Time.get_ticks_usec() - t0 < budget or not worked):
			done = gen.step(_gen_job, 1)
			worked = true
		_note_work(_gen_job, Time.get_ticks_usec() - tg)
		if done:
			_gen_job = null
		if Time.get_ticks_usec() - t0 >= budget:
			break
	if apart:
		_tend_away(reach)
	var spent := Time.get_ticks_usec() - t0
	gen_us += spent
	return spent


## Keeps the generator's worker thread at work: takes the terrain it finished (the chunk
## goes into the world at once; the neighbours' trees that reach into a chunk made again are
## grown by the main thread, after the job going on) and gives it the next terrain in the
## order of making.
func _tend_away(reach: int) -> void:
	if _away_job != null and gen.landed(_away_job):
		var tg := Time.get_ticks_usec()
		var done: bool = gen.step(_away_job, 0)
		_note_work(_away_job, Time.get_ticks_usec() - tg)
		if done:
			_away_job = null
		elif _gen_job == null:
			_gen_job = _away_job
			_away_job = null
	if _away_job != null or not gen.has_room():
		return
	var need := _wanted_needed(reach, NEED_AWAY)
	if need.is_empty() and not wanted_only:
		need = _next_needed(reach, NEED_AWAY)
	if need.is_empty():
		return
	if Journal.trace_sink.is_valid():
		Journal.trace("server: chunk %s's terrain to the worker" % [need[0]])
	_away_job = gen.start(need[0], WorldGen.TERRAIN, true)


## Generates what chunk `key` needs to be meshed at once (the loading screen, tools),
## after the job going on.
func make_chunk(key: Vector2i) -> void:
	var t0 := Time.get_ticks_usec()
	if _gen_job != null:
		var tg := Time.get_ticks_usec()
		while not gen.step(_gen_job, 1 << 30):
			pass
		_note_work(_gen_job, Time.get_ticks_usec() - tg)
		_gen_job = null
	_finish_away()
	# The chunks it needs nearest to the player first (see WorldGen.needed).
	var toward: Variant = _nearest_zone(key) if not _zones.is_empty() else key
	var need: Array = gen.needed(key, toward)
	while not need.is_empty():
		var job: WorldGen.Job = gen.start(need[0], need[1])
		if job == null:
			break
		var tg := Time.get_ticks_usec()
		while not gen.step(job, 1 << 30):
			pass
		_note_work(job, Time.get_ticks_usec() - tg)
		need = gen.needed(key, toward)
	gen_us += Time.get_ticks_usec() - t0


## Waits for the terrain the worker is at (WorldGen.AT_ONCE) and grows its trees.
func _finish_away() -> void:
	if _away_job == null:
		return
	var tg := Time.get_ticks_usec()
	while not gen.step(_away_job, WorldGen.AT_ONCE):
		pass
	_note_work(_away_job, Time.get_ticks_usec() - tg)
	_away_job = null


## Forgets up to `n` chunks beyond DROP of every zone (WorldGen.forget); chunks the
## players changed stay, and so does the chunk of the job going on: forgotten under it
## (a teleport far away), its end found its layout gone (a script error in WorldGen.step
## at the SHAPED stage, progress_test 2026-11-12).
func forget_far(n := DROPS_PER_CALL) -> void:
	_look(_zone_reach if _zone_reach > 0 else reach())
	var far := drop()
	while not _drop_queue.is_empty() and n > 0:
		var key: Vector2i = _drop_queue.pop_back()
		if (_gen_job != null and _gen_job.key == key) or (_away_job != null and _away_job.key == key):
			continue
		if _distance(key) > far and gen.forget(key):
			_all_made = false
			n -= 1


## Adds the time a job took to its kind of work: a chunk from the save comes back
## SHAPED in place of its terrain.
func _note_work(job: WorldGen.Job, us: int) -> void:
	var kind := "shapes"
	if job.stage == WorldGen.TERRAIN:
		kind = "terrain"
	elif job.stage == WorldGen.PLANTED:
		kind = "trees"
	if not job.restore.is_empty():
		kind = "saved"
	work_us[kind] = work_us.get(kind, 0) + us


## The time spent on each kind of work since the last call (usec by kind), and the
## count starts anew.
func take_work() -> Dictionary:
	var spent := work_us
	work_us = {}
	return spent


## How many stages are still to be made for the chunks within `reach` of the zones.
func stages_left(reach := ZONE) -> int:
	if gen == null:
		return 0
	var seen := {}
	var left := 0
	for z in zones():
		for dz in range(-reach - 1, reach + 2):
			for dx in range(-reach - 1, reach + 2):
				var key := Vector2i(z.x + dx, z.y + dz)
				if seen.has(key):
					continue
				seen[key] = true
				var d := maxi(absi(dx), absi(dz))
				var want := WorldGen.SHAPED if d <= reach else WorldGen.PLANTED
				left += maxi(0, want - gen.stage_of(key))
	return left
