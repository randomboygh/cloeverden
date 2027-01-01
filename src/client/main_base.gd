extends Node
## The game's scene, part 1 (see main.gd): the scripts it builds the modules from and the
## modules' fields, the world played and its settings.


const Journal := preload("res://src/shared/log/journal.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
## The test world's plan, compiled only for the test world (WorldStore.TEST_SEED), the
## demo world's (WorldStore.DEMO_SEED) and the benchmark's (WorldStore.BENCH_SEED).
const TEST_GROUND := "res://src/shared/world/test_manor.gd"
const DEMO_WORLD := "res://src/shared/world/demo_world.gd"
const BENCH_LAND := "res://src/shared/world/bench_land.gd"
const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")
const SkyScript := preload("res://src/client/view/light/sky.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Controls := preload("res://src/client/input/controls.gd")
const Bot := preload("res://src/client/input/pilot/bot.gd")
const BuildMode := preload("res://src/client/input/building/build_mode.gd")
const FarmMode := preload("res://src/client/input/building/farm_mode.gd")
const CameraRig := preload("res://src/client/view/camera/camera_rig.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const Keys := preload("res://src/client/input/keys.gd")
const Props := preload("res://src/client/game/props.gd")
const CharacterScript := preload("res://src/client/game/character.gd")
const Trip := preload("res://src/client/game/trip.gd")
const Moving := preload("res://src/client/game/moving.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Storms := preload("res://src/shared/game/nature/storms.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Session := preload("res://src/shared/game/session.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const PlayLog := preload("res://src/client/game/play_log.gd")
const Connection := preload("res://src/client/net/connection.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const RemoteGen := preload("res://src/client/net/remote_gen.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const RemoteWorkshop := preload("res://src/client/net/remote_workshop.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const RemoteClock := preload("res://src/client/net/remote_clock.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const RemoteActions := preload("res://src/client/net/remote_actions.gd")
const HandsScript := preload("res://src/client/view/figures/hands.gd")
const CursorScript := preload("res://src/client/input/cursor.gd")
const AimMarks := preload("res://src/client/view/marks/aim_marks.gd")
const SettingsScript := preload("res://src/client/ui/settings/settings.gd")
const AutoQuality := preload("res://src/client/ui/settings/auto_quality.gd")
const ModReload := preload("res://src/client/mod_reload.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Caches := preload("res://src/client/caches.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const PlayerScript := preload("res://src/client/view/figures/player.gd")
const OthersScript := preload("res://src/client/view/figures/others.gd")
const InstrumentsScript := preload("res://src/client/audio/instruments.gd")
const SignLabelsScript := preload("res://src/client/view/models/sign_labels.gd")
const WallMirrorsScript := preload("res://src/client/view/models/wall_mirrors.gd")
const BoatsScript := preload("res://src/client/view/models/boats.gd")
const CreaturesScript := preload("res://src/client/game/creatures.gd")
const IceViewScript := preload("res://src/client/view/effects/ice_view.gd")
const AiDebugScript := preload("res://src/client/view/shaders/ai_debug.gd")
const Hud := preload("res://src/client/ui/hud/hud.gd")
const PerfPanel := preload("res://src/client/ui/debug/perf_panel.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const EffectsScript := preload("res://src/client/view/effects/effects.gd")
const AirEffectsScript := preload("res://src/client/view/effects/air_effects.gd")
const WaterEffectsScript := preload("res://src/client/view/effects/water_effects.gd")
const NatureEffectsScript := preload("res://src/client/view/effects/nature_effects.gd")
const TreeHitsScript := preload("res://src/client/view/effects/tree_hits.gd")
const BushBrushScript := preload("res://src/client/view/effects/bush_brush.gd")
const DiveView := preload("res://src/client/view/camera/dive_view.gd")
const RainWall := preload("res://src/client/view/effects/rain_wall.gd")
const FightFx := preload("res://src/client/view/effects/fight_fx.gd")
const NearAir := preload("res://src/client/view/effects/near_air.gd")
const WhaleView := preload("res://src/client/view/effects/whale_view.gd")
const MeteorView := preload("res://src/client/view/effects/meteor_view.gd")
const RainSplashes := preload("res://src/client/view/effects/rain_splashes.gd")
const Steam := preload("res://src/client/view/effects/steam.gd")
const HotSprings := preload("res://src/client/view/effects/hot_springs.gd")
const FireShadowsScript := preload("res://src/client/view/light/fire_shadows.gd")
const SunRaysScript := preload("res://src/client/view/light/sun_rays.gd")
const TracksScript := preload("res://src/client/world/tracks.gd")
const Footfalls := preload("res://src/client/world/footfalls.gd")
const RoofMap := preload("res://src/client/world/roof_map.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const MainMenu := preload("res://src/client/ui/menu/main_menu.gd")
const DeathScreen := preload("res://src/client/ui/hud/death_screen.gd")
const KitScreen := preload("res://src/client/ui/kit/screen.gd")
const DeathFx := preload("res://src/client/view/effects/death_fx.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")
const SaveGame := preload("res://src/client/save_game.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")
const OldSaves := preload("res://src/client/old_saves.gd")
const Away := preload("res://src/client/away.gd")
const PresenceWatch := preload("res://src/client/presence_watch.gd")
const SoundScript := preload("res://src/client/audio/sound.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Trail := preload("res://src/client/game/trail.gd")
const Seen := preload("res://src/client/game/seen.gd")
const Deposits := preload("res://src/client/game/deposits.gd")
const Team := preload("res://src/client/game/team.gd")
const Crew := preload("res://src/client/game/crew.gd")
const Trade := preload("res://src/client/game/trade.gd")
const Duel := preload("res://src/client/game/duel.gd")
const Thanks := preload("res://src/client/game/thanks.gd")
const HomeChores := preload("res://src/client/game/home_chores.gd")
const Errands := preload("res://src/client/game/errands.gd")
const PlaceNames := preload("res://src/client/game/place_names.gd")
const BoardPlay := preload("res://src/client/game/board_play.gd")
const Carry := preload("res://src/client/game/carry.gd")
const ZipRide := preload("res://src/client/game/zip_ride.gd")
const Horseback := preload("res://src/client/game/horseback.gd")
const Carts := preload("res://src/client/game/carts.gd")
const Hidden := preload("res://src/client/game/hidden.gd")
const Land := preload("res://src/client/game/land.gd")
const LandView := preload("res://src/client/view/marks/land_view.gd")
const PeaceView := preload("res://src/client/view/marks/peace_view.gd")
const PlanView := preload("res://src/client/game/plan_view.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const DrawCensus := preload("res://src/client/view/shaders/draw_census.gd")
const Benchmark := preload("res://src/client/ui/bench/benchmark.gd")
const RenderToggles := preload("res://src/client/view/shaders/render_toggles.gd")
const ShaderEntries := preload("res://src/client/view/shaders/shader_entries.gd")
const ShaderWarmup := preload("res://src/client/view/shaders/shader_warmup.gd")
const ShaderQueue := preload("res://src/client/view/shaders/shader_queue.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")
const WorldAhead := preload("res://src/client/view/shaders/world_ahead.gd")
const Calm := preload("res://src/client/common/calm.gd")
const GlWatch := preload("res://src/client/ui/debug/gl_watch.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const FreezeLog := preload("res://src/client/ui/debug/freeze_log.gd")
const StartTimes := preload("res://src/client/ui/debug/start_times.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
const Leftovers := preload("res://src/client/ui/debug/leftovers.gd")
const TouchGuard := preload("res://src/client/ui/kit/touch_guard.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const Numbering := preload("res://src/shared/world/numbering.gd")
const WorldShader := preload("res://shaders/world.gdshader")
const WaterShader := preload("res://shaders/water.gdshader")
const GrassShader := preload("res://shaders/grass.gdshader")
const LeavesShader := preload("res://shaders/leaves.gdshader")
const LeafShadowShader := preload("res://shaders/leaf_shadow.gdshader")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const TreeVolumeShader := preload("res://shaders/tree_volume.gdshader")

const CELL := WorldData.CELL

var world
var gen: WorldGen
var player
var creatures
## What the animals near have in mind, drawn over them while the playtest switch is on.
var ai_debug
## The ice's holes and thawed spots for the shaders (IceView).
var ice_view
## The other players on the screen (С3.3).
var others
## The text of the signs near, over them (SignLabels).
var sign_labels
## The figures seen in the mirrors on walls (WallMirrors).
var wall_mirrors
## The rafts and boats on the water (Boats).
var boats
var effects
## How a fight feels: the camera, the streaks, the sparks (FightFx).
var fight_fx: FightFx
var fire_shadows
## God rays among the trees, patches of sun and dust in them (SunRays).
var sun_rays
var tracks
## What the player's feet leave there (Footfalls).
var footfalls
var roof: RoofMap
var hud
## The performance panel (PerfPanel): Main makes it before any module, so every module may
## mark its work in it from its first frame; the HUD shows it.
var perf
## The hidden view that builds the shaders before they are needed (see shader_warmup.gd):
## `shaders` for the whole game, `warmup` the same while it builds them ahead, behind the
## loading screen.
var shaders: ShaderWarmup
var warmup: ShaderWarmup
## The shaders the browser builds while the world is made (ShaderQueue), null off the web and once the loading is over.
var shader_queue: ShaderQueue
var chunks: ChunkStreamer
var sky: SkyScript
## The client's copy of the clock (the server's is `session.clock`).
var clock: RemoteClock
var controls: Controls
## Plays by itself when the command line asks (`--bot`, a playtest's bots), else null.
var bot: Bot
## The build mode (palette, shapes, the blueprint's strokes and its building).
var build: BuildMode
## The farming mode (its palette, the marks of the work on the ground and their work).
var farm: FarmMode
var view: CameraRig
var props: Props
var character: CharacterScript
## Going somewhere far: the place is built first (Trip).
var trip: Trip
## Moving house to another world, a playtest action (Moving): the move coming into this world.
var moving: Moving
var gathering: Gathering
## The markers the player set on the map.
var markers: Markers
## The way the player walked lately, drawn on the maps.
var trail: Trail
## What the player saw of others on earlier visits of a server's world, for the maps.
var seen: Seen
## The ore, clay and salt the player has seen (Deposits), for the maps.
var deposits: Deposits
## The player's team and the invitations to one, as the server tells them.
var team: Team
## Work in a group: what the player may join and whom they help, as the server tells it.
var crew: Crew
## The player's trade with another player, as the server tells it (Protocol.TRADE).
var trade: Trade
## The player's duel with another player, as the server tells it (Protocol.DUEL).
var duel: Duel
## Who carries the player on their back and whom the player carries (Protocol.CARRY).
var carry: Carry
## The rope the player tied to a post and the zip line they ride (Protocol.ZIP).
var zip: ZipRide
## The thanks for what players built (Protocol.THANKS).
var thanks: Thanks
## What waits for the player at home (Protocol.HOME_CHORES).
var home_chores: HomeChores
## What the team, or the player alone, needs gathered and done (Protocol.ERRANDS).
var errands: Errands
## The names given to mountains, lakes and islands (Protocol.PLACE_NAMES).
var place_names: PlaceNames
## The news of the player's draughts and chess (BoardGames).
var board_play: BoardPlay
## The horses under their riders, and the gallop of the player's own (Protocol.RIDE).
var horseback: Horseback
var carts: Carts
## The players this one hid: their chat, gestures and asks are not shown.
var hidden: Hidden
## The land claimed and the painting of it, as the server tells them.
var land: Land
## The rules of play the playtest page sets (free building, tool wear, instant crafting).
var rules: Rules
## The world being played and the rules run over it, once the world is made, on the
## server inside the game; `actions` and `storms` are its (the client still reads them
## for the cells changed and the wind: С2.3), and so are the clock and the things placed
## the saves and the playtest page write to (until С4 and С5).
var session: Session
## The server inside the game (single player) and the client's connection to it: what
## the player asks of the rules goes through `net` (Protocol); `character` and `workshop`
## are the client's copies of the player's, kept by `mirror` from the server's events.
var host: LocalHost
var net: Connection
var mirror: Mirror
## The way onto a server: the socket to one far away (`link.socket`, null in a world of
## this device), the address joined, its welcome, the server made here from the menu
## and the server's mods' files (ServerLink). Over a socket `host` and `session` are null:
## the world comes from the server through `world_maker` (RemoteGen). Made with the node,
## so a test can set the address before the scene starts.
var link := ServerLink.new(self)
## What orders the world made around the player: the session over the loop, the
## generator copy over a socket (make_chunk, make_chunks, forget_far, take_work).
var world_maker
## The rules of what the hands do to the world (dig, build, chop, gather).
var actions: WorldActions
## What strong wind does to the trees and bushes around the player.
var storms: Storms
var workshop: RemoteWorkshop
## The client's copies of the things placed and the animals (the server's are
## `session.placed` and `session.wildlife`).
var placed: RemotePlaced
## The client's copy of the blueprint's ghost cells (the server's is `session.plans`).
var plans := Plans.new()
## What is drawn in chalk on the walls and floors near the player, as the server told (Drawings).
var drawings := Drawings.new()
## The peaceful circle round a server's start drawn over the ground (Land.peace).
var peace_view: PeaceView
## The blueprint drawn (PlanView): the build mode carries its ghost things (PlanView.things).
var plan_view: PlanView
var wildlife: RemoteWildlife
var hands: HandsScript
var cursor: CursorScript
## The wedge of a drawn weapon's aim and the outline of the one aimed at (WeaponAim shows them).
var aim_marks: AimMarks
var settings: SettingsScript
## The graphics quality the game picks itself («Качество → Авто»).
var auto_quality: AutoQuality
## The hot reload of the mods' data (the files watched on a computer, «Перечитать данные модов»).
var mod_reload: ModReload
## The buses, the ear, one-off sounds and the loops of nature.
var sound: SoundScript
## The players' music heard (decision 210): melodies, live notes, the player's own melodies.
var instruments: InstrumentsScript
var save: SaveGame
## The player's map kept on their device: with the save, or for a server's world by itself.
var map_keeper: MapKeeper
## The game in the background: muted, a game here paused.
var away: Away
## Tells the server whether the player looks at the game (Presence).
var presence: PresenceWatch
var menu: MainMenu
## How the player plays, counted with their consent («Подробные данные», «Как я играю»).
var play_log: PlayLog
var death_screen: DeathScreen
var death_fx: DeathFx
## Counts the frame's draw calls by what is drawn (the playtest page, «Отладка»).
var draw_census: DrawCensus
## Runs the game through what changes the frame rate and reports it («Настройки» → «Другое»
## → «Бенчмарк», the report a tab of «Аналитика»).
var benchmark: Benchmark
## Parts of the picture hidden from «Тестирование» to find a fault (RenderToggles).
var render_toggles: RenderToggles
## Marks what the game did for the freezes' log, and shows the log («Отладка»).
var freeze_log: FreezeLog
## Keeps the GUI from a control removed under a finger (TouchGuard).
var touch_guard := TouchGuard.new()
var ready_to_play := false

## The build order (docs/ARCHITECTURE.md «The build order»): Main makes the game in these
## phases, one after the other; each may use what the ones before it made, and a module
## run from a phase on needs no null guard for what that phase or an earlier one made.
## MODULES: _ready, the modules of the whole game (input, settings, sound, the save, the
## view, the copies); UI: the interface; WORLD: the world and the 3D scene around the
## player (start_world, or _join_world over a socket); PLAY: the place around the start
## built, play begins (ready_to_play). The menu comes between UI and WORLD.
enum Phase {NONE, MODULES, UI, WORLD, PLAY}
## The fields each phase makes: `_reach` reports one still null as an error, so the order
## is checked, not only written (`missing`, which save_test checks).
const BUILT_BY := {
	Phase.MODULES: ["perf", "team", "crew", "land", "controls", "build", "farm", "settings", "auto_quality",
		"mod_reload", "sound", "save", "rules", "view", "chunks", "sky", "clock", "props", "placed",
		"wildlife", "character", "trip", "gathering", "hands", "workshop", "mirror", "markers", "trail", "deposits",
		"world_root", "death_fx"],
	Phase.UI: ["hud", "death_screen", "draw_census", "render_toggles", "freeze_log"],
	Phase.WORLD: ["gen", "world", "world_maker", "roof", "actions", "player", "drifts_root", "tracks",
		"footfalls", "creatures", "ice_view", "ai_debug", "others", "sign_labels", "wall_mirrors", "boats", "effects", "fire_shadows",
		"sun_rays", "cursor", "peace_view", "plan_view"],
	Phase.PLAY: ["shaders"],
}
## The phase the game has reached.
var phase := Phase.NONE
## The game reached phase `p` (Phase): a module waiting for the world can connect here
## instead of asking every frame whether it is there.
signal phase_reached(p: int)
## The player's tame bird warns of beast `id` of `kind`, now at `at` (Protocol.WARNED): BeastMarks.
signal warned_of(id: int, kind: String, at: Vector3)
## The main menu's own scene (start.gd) while this one is built behind it, a step a frame (rest.gd); null once Main has
## taken its menu over (take_over), or for a scene that starts by itself.
var behind: Node = null
## What goes on loading the scripts the menu's windows need, until a world is asked for (rest.gd); null for none.
var rest = null
## What makes ahead, behind the menu, what every world needs (WorldAhead), until one is asked for; null for none.
var ahead: WorldAhead
## Tests and tools start the world from the saved settings without the main menu,
## and nothing is saved unless they give a `save_root` (see WorldStore.root).
var skip_setup := false
var save_root := ""
## The seed and WorldGen settings of the world being played.
var world_seed := 0
var world_options := {}
## The bundles of the mods the world is played with (see Mods).
var world_mods: Array = []
## When the scene started, for the load time.
var start_ms := 0
## The world's loading was started (begin_world): only once the player asks for it
## behind the main menu, at once for tests, tools and a server joined.
var world_started := false


## The fields phase `p` makes (BUILT_BY) that are still null: none once it is reached.
func missing(p: Phase) -> Array:
	var out := []
	for name: String in BUILT_BY.get(p, []):
		if get(name) == null:
			out.append(name)
	return out


## The game reached phase `p` (Phase): every field it makes (BUILT_BY) must be there.
func _reach(p: Phase) -> void:
	for name: String in missing(p):
		Journal.error("main", "the build order is broken: %s is not made by phase %s" % [name, Phase.keys()[p]])
	phase = p
	phase_reached.emit(p)
