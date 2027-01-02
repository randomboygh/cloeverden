extends RefCounted
## Game settings, part 1 (see settings.gd): the scripts they use, the saved settings with
## their defaults and tables, the playtest switches' fields, and the readers of the values
## every later part uses.

const Crt := preload("res://src/client/view/camera/crt.gd")
const TiltShift := preload("res://src/client/view/camera/tilt_shift.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Content := preload("res://src/shared/content/content.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Choices := preload("res://src/client/common/choices.gd")
const RuleChoices := preload("res://src/shared/game/player/choices.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Playtest := preload("res://src/client/net/playtest.gd")
const Keys := preload("res://src/client/input/keys.gd")
## Loaded as the options of a new world are asked for: the main menu's scene goes without it (src/client/start.gd).
const KNOWN_BIOMES := "res://src/client/game/known_biomes.gd"

const Journal := preload("res://src/shared/log/journal.gd")
const PATH := "user://settings.cfg"
## The playtest switches «Сохранить» of «Тестирование» keeps (save_test), in section
## "test" of the same file: loaded with the settings, they are used only in the developer
## mode (testing_unlocked, set_testing), so a start begins with them once it is on;
## «По умолчанию» there puts them back as they come and forgets them (reset_test). The
## rest (the clock, the weather) is the world's or the moment's.
const TEST_SAVED := ["player_speed", "skill_rate", "air_jumps", "noclip", "revive_at_death", "free_build", "tool_wear",
	"no_overload", "endless_resources", "instant_craft", "free_items", "no_hunger", "no_thirst", "no_illness", "no_fatigue", "no_cold",
	"no_fall_damage", "invulnerable", "animal_attacks", "time_boost", "shadow_map", "debug_tips", "keys_log",
	"free_view", "first_person", "perspective", "air_temp", "wind_strength", "wind_dir", "decay_days", "card_bots"]
## The switches of the survival section, each with its value that means «survival on»
## (set_survival turns them all at once).
const SURVIVAL := {"no_hunger": false, "no_thirst": false, "no_illness": false, "no_fatigue": false, "no_cold": false,
	"no_fall_damage": false, "invulnerable": false, "animal_attacks": true}
## «Упрощённый режим» (the settings' «Автоматические действия»): every switch of a thing the game does by
## itself for the player, on or off at once: the right tool into the hand (AutoTool), resowing a bed reaped,
## eating and drinking from the bag (QuickNeeds), a tap beyond the reach walked to (TapWalk), the parts a
## thing lacks queued before it (craft), the door's ghost in a room drawn
## and what a blueprint lacks made (build mode).
const AUTOMATIONS := ["auto_tool", "resow", "auto_eat", "tap_walk", "craft_parts", "build_room_door", "build_make_lacking",
	"work_lock", "work_quarry", "work_plants", "work_seeds", "work_fish", "auto_sharpen", "auto_torch", "auto_bandage",
	"follow_player"]
## Those of them in «Автоматическая работа», which has a switch over them all of its own (the user's pick 2026-12-25): the
## lock on the action button with what it goes on with (WorkLock), what the body sees to by itself (SelfCare), following a
## player (FollowWalk).
const WORKS := ["work_lock", "work_quarry", "work_plants", "work_seeds", "work_fish", "auto_sharpen", "auto_torch",
	"auto_bandage", "follow_player"]
## The pickup's modes the simple mode sets (ActionsGather.PICKUP_ALL and PICKUP_NONE).
const SIMPLE_PICKUP_ON := 0
const SIMPLE_PICKUP_OFF := 3
## The language the tools and the scene tests play in, whatever the settings say ("" none):
## the tests read the Russian they are written in, the screenshots ask for one.
static var language_override := ""
## Where the settings are read and saved: PATH, but the scene tests keep theirs apart
## (a tool that saves settings, shot.gd, would change what they play).
static var path := PATH
## How fast the clock runs: 1.0 is a 4 minute day (Sky.DAY_LENGTH); the default 0.1 is
## a 40 minute day, slow enough for the meditative pace.
const TIME_SPEEDS := [0.05, 0.1, 0.2, 0.5, 1.0]
## Days a season lasts («Длина сезона», Clock.season_days); the default two weeks.
const SEASON_DAYS := [3.0, 7.0, 14.0, 21.0, 28.0]
## How much larger than normal the world pixel is, «очень мелкий» to «крупный»; the
## image gets that much smaller (a smaller pixel shows more of the world, and costs more
## to draw).
const PIXEL_SIZES := [0.75, 0.875, 1.0, 1.25, 1.5]
## «Предел FPS» (`fps_limit` an index): none, «ровно» (STEADY_FPS: a divisor of the screen's rate the device keeps,
## FramePace), or a fixed rate; 20 and 40 are divisors of 60 and 120 Hz, 45 of 90 Hz (optimization row 23).
const FPS_LIMITS := [0, STEADY_FPS, 20, 30, 40, 45, 60]
const STEADY_FPS := -1
## «Вертикальная синхронизация» (`vsync`, a computer only): on, adaptive (on while the frames keep the screen's
## rate, off when they fall behind), off (the frames as fast as they come, the picture may tear).
const VSYNC_MODES := [DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_DISABLED]
## The steps of «Качество теней» (`shadow_quality`, see DEFAULTS).
const SHADOWS_OFF := 0
const SHADOWS_LOW := 1
const SHADOWS_MEDIUM := 2
const SHADOWS_HIGH := 3
const SHADOWS_VERY_HIGH := 4
## The sun's shadow map on «очень высокое» at the least (user 2026-12-11): a phone's 1024 doubled.
const VERY_HIGH_MAP := 2048
## The settings that are saved, with their defaults.
const DEFAULTS := {
	# The language of the game (Lang.LANGS); "" until the first launch puts the
	# device's there (Lang.of_device).
	"language": "",
	# The measures the player reads: metres, kilograms and °C, or feet, pounds and °F (Units.imperial); the clock of
	# twenty-four or twelve hours; which of Measure.DATES a date is written in. 0: as the device has it (DeviceForms).
	"units": 0,
	"clock_format": 0,
	"date_format": 0,
	"time_speed": 1,
	"season_days": 2,
	# The time of day follows the device's clock (Clock.real_time).
	"real_time": false,
	# The season follows the device's calendar (Clock.real_season).
	"real_season": false,
	# The weather is the real one where the device is: the server inside the game asks
	# for it (LocalHost.real_weather); a server far away has its own setting.
	"real_weather": false,
	# What a death takes in a world of this device (an index into Rules.DEATH_LOSSES; a server has its own rule).
	"death_loss": 1,
	# The graphics settings are moved by the game itself to keep the frames between 30 and
	# 60 a second (AutoQuality); any of them changed by hand turns it off (set_value).
	"auto_quality": true,
	# The highest step of AutoQuality.STEPS the game may go up to (0 the best): a try up
	# that slowed the game down sets it, picking «Авто» again clears it.
	"auto_ceiling": 0,
	# «Качество теней» (user 2026-12-11), one row for every shadow: SHADOWS_OFF none (the sun's, the moon's and the
	# fires', drawn or real); SHADOWS_LOW the sun's and the moon's, and those of every fire, torch and lamp drawn on
	# the ground (FireShadows); SHADOWS_MEDIUM the nearest light's real one too (Effects.SHADOW_FIRE_REACH), the
	# slowest thing to draw at night, falling on the things set down and the animals too (PixelView.shadow_on_things,
	# the row «Тень на вещах» before); SHADOWS_HIGH «realistic»: the bushes and the crowns cast their own from the
	# sun (ChunkStreamer.shadows_all), the next nearest light the player's real shadow (Effects.real_all);
	# SHADOWS_VERY_HIGH every light near casts a real shadow of everything (Effects.all_real), the torch beside a fire
	# too, the tall grass and the ears cast theirs from the lights with a real shadow (ChunkStreamer.grass_shadows,
	# user 2026-12-11: on high only), the sun's map at least VERY_HIGH_MAP. High by
	# default (user 2026-12-10); a phone's auto quality steps down to low first (AutoQuality.STEPS).
	"shadow_quality": 3,
	# The weather's particles, the fires' sparks and smoke, the fireflies and the pollen.
	"effects": true,
	# «Объёмные осадки»: the rain, snow, hail, sand and ash near the viewer, big and soft (Effects.set_deep); in no preset, on
	# till it is switched off (user 2026-12-26).
	"deep_fall": true,
	# The small effects (the user's ask 2026-11-15, «Эффекты» in the settings): on the
	# water 0 none, 1 rings, splashes, steam, glints and the sun's path, 2 those and the
	# figures mirrored (WaterEffects, AirEffects.path_on); the fluff, midges and dragonflies
	# (NatureEffects.on); breath and dust under the feet (AirEffects.breath_on,
	# NatureEffects.dust_on); the air trembling over fires and hot ground
	# (AirEffects.heat_on); drops of rain on the screen (AirEffects.drops_on).
	"water_fx": 2,
	"nature_fx": true,
	"body_fx": true,
	"heat_fx": true,
	"drops_fx": true,
	# Sunlight among the trees in clear weather and after rain: god rays, patches of sun, dust (SunRays).
	"sun_rays": true,
	# «Деревья: лёгкие»: a tree in leaf draws its wood lighter and without its outline (TreeVolumes.set_light), on in
	# every preset (user 2026-12-11: «высокое» too); «подробные» only by hand.
	"light_trees": true,
	# The contour round the things of voxels: a soft dark line a pixel wide (VoxelContour, the user's ask 2026-12-22).
	# Off, their meshes have none of it and nothing is spent on it. Not in the presets.
	"contour": true,
	# Fog drawn on the ground, deep in the low places (Sky._update_fog); off, a plain haze.
	"fog": true,
	# A haze over the chunks on the screen not built yet and the edge of the ones built
	# (ChunkStreamer.set_haze, EdgeHaze), instead of the empty background. On by default;
	# it was off by default under the key `edge_haze`, which saved files still hold and
	# load ignores, so every player gets it on once.
	"edge_mist": true,
	# How smooth the outlines of shores, lake beds and cliffs are drawn (GroundShift.STRENGTHS): 0 along the cells, 1 softer,
	# 2 smooth (the user's pick 2026-12-28). Not part of the quality presets.
	"outlines": 2,
	# The retro palette of the world (Crt.PALETTES: none, NES, 1 bit, CGA, lilac) and the size of
	# its pixels (Crt.PIXELS: 1×, 2×, 4×). Not part of the quality presets.
	"palette": 0,
	"retro_pixel": 0,
	# The screen effect over the world (Crt.LOOKS): 0 off, 1..3 the old screens (soft, old, tape), 4 and 5 the LCD
	# (plain, inverted), 6 the ink drawing. Not part of the quality presets.
	"crt": 0,
	# Red and blue drifting apart towards the screen's edges (grade.gdshader `chroma`, Crt.CHROMA). Not part of the
	# quality presets.
	"chroma": false,
	# A faint glow and softness towards the edges (grade.gdshader `soft_glow`, Crt.SOFT_GLOWS): off, weak, strong.
	# Not in the presets.
	"soft_glow": 0,
	# The world blurred towards the top and the bottom of the screen (TiltShift.LEVELS): off, weak, strong. Not in the presets.
	"tilt_shift": 0,
	"pixel_scale": 2,
	"fps_limit": 0,
	"vsync": 0,
	# The interface and the touch controls size, «очень мелкий» to «крупный» (see
	# Hud.UI_SIZES, Hud.CONTROL_SIZES).
	"ui_size": 2,
	"control_size": 2,
	# The list of the keys in the corner of a computer's screen (Hud._place_keys), off by default: a newcomer has the
	# controls card instead; who played before it came keeps the list, saved as shown (the user's pick 2026-12-22).
	"show_help": false,
	# The controls card (ControlsCard) still has to open by itself as the player enters a world: on from the game's
	# first start of all (SettingsStore.load finds no settings) until it was read.
	"controls_due": false,
	# How the next long freeze is told of (HudMenus.offer_report): by a card with the report's button, or by a line, after
	# a card the player closed or left alone; a report sent brings the card back (the user's pick 2026-12-23).
	"freeze_quiet": false,
	# The hint by the mouse pointer of what its buttons and the action key do, after a second in one frame
	# (Controls.action_hints, PointerWords); off, only while the hint key (Alt) is held.
	"action_hints": true,
	# The chat and the gestures in single player too (Hud.show_social); on a server
	# they always show.
	"solo_social": false,
	# The statistics button in the top row (Hud.show_stats_button); hidden by default
	# (decision 186). F3 opens the panel on a computer either way.
	"stats_button": false,
	# The novelty marks (NewsMarks) and the red dots of something unread (Kit.dot): 0 both,
	# 1 only the red dots, 2 none.
	"news_marks": 0,
	# «Показать все настройки»: every option in its place, the detailed ones not folded under a strip (MainOptions).
	"all_settings": false,
	# The newcomer's hints: the line «next step» through the first game day (NextStep; decision 242). Its cross
	# puts them off on this device.
	"first_steps": true,
	# The right hand's slot on the hotbar of a phone held upright (Hud.show_second_hand);
	# hidden by default, its room goes to one more slot of the bag.
	"second_hand": false,
	# The body eats and drinks from the bag by itself when hungry or thirsty (QuickNeeds._auto);
	# off by default (the user's pick, 2026-12-19).
	"auto_eat": false,
	# Invitations to a team only from one near (Team.near_only, told to every server on
	# joining; queue 2ж item 3): off by default, anyone in the world may invite.
	"invites_near_only": false,
	# The touch controls for the left hand (Hud.set_left_handed): the stick on the right,
	# the jump and the action buttons on the left.
	"left_handed": false,
	# The touch stick floats (Hud.set_floating_stick): a finger in its part of the screen
	# brings it under itself; off by default, it stands in its place (the user's pick).
	"floating_stick": false,
	# The dash (Dash.by): 0 by the stick or a walking key pushed twice, 1 by a button that shows with an enemy near.
	"dash_by": 0,
	# A tap beyond the reach on a tree, a bush, a thing or a cell walks the body there and does what the tap
	# does (TapWalk; backlog 2м item 7, on by default).
	"tap_walk": true,
	# The action button held and pulled down is locked, and the work it was at goes on by itself: tree after tree,
	# ore level by level, bush after bush (WorkLock).
	"work_lock": true,
	# What it goes on with past trees, ore and berries (WorkBase.SWITCHES): a quarry level by level, plants and mowing, a
	# seed where a tree was felled, fishing and panning.
	"work_quarry": true,
	"work_plants": true,
	"work_seeds": true,
	"work_fish": true,
	# What the body sees to by itself (SelfCare): a worn tool sharpened with a whetstone of the bag, a light in the dark, a
	# wound bound up. Each uses up what is in the bag, so they are off by default, as `auto_eat` is.
	"auto_sharpen": false,
	"auto_torch": false,
	"auto_bandage": false,
	# «Идти следом» on the card of another player (PersonMenu, FollowWalk).
	"follow_player": true,
	# Left alone, the buttons fade after 30 s (1), and the always-on screen comes after a minute (2)
	# (HudFade; backlog 2м item 8, off by default).
	"fade_hud": 0,
	# Where the asks of other players stand (AskList.PLACES; the owner's pick 2026-12-22): 0 at the top
	# in the middle, 1 with the toasts on the left, 2 over the hotbar.
	"asks_place": 0,
	# How the playing cards look (CardFace; the owner's pick 2026-12-30): 1 the usual suits with the forest's court.
	"card_look": 1,
	# Where the bag's window stands on a phone held upright (Hud.set_low_windows): 0 in the
	# middle, 1 at the bottom over the hotbar, 2 at the bottom over the hotbar too.
	"low_windows": 0,
	# The corner of the screen (see Hud._place_top): the minimap small, as it comes or
	# large (Minimap.SIDES), the level buttons beside it and the camera cross under it.
	"minimap_size": 1,
	# The kinds the maps leave out (MapLayers.KINDS, the whole map's «Показывать на карте»), comma-separated:
	# at first what matters little (the user, 2026-12-31): lairs, doors with fences, furniture.
	"map_hidden": "lairs,parts,decor",
	# The crosses and the sacks of deaths tell who died there and of what (SignLabels.show_deaths,
	# «Кто здесь погиб»; 2о item 6): on by default.
	"death_words": true,
	# The computer's window (see settings_fullscreen.gd): 0 a window with its frame, 1 a
	# window without a frame over the whole screen, 2 full screen. Not used in a browser.
	"window_mode": 0,
	"level_buttons": true,
	# The level column folded into one button that opens it for a while (Hud.CROSS_OPEN), or open.
	"level_folded": true,
	"camera_buttons": true,
	# The photo mode's button: in the camera cross's corner, right of the folded cross, or alone.
	"photo_button": true,
	# The camera cross folded into one button that opens it for a while (Hud.CROSS_OPEN), or open (1).
	"camera_cross": 0,
	# Two fingers on the world turn the camera and, pinched, step `pixel_scale` (CameraGestures);
	# off by default (the user, 2026-12-21): a stray second finger turned the view.
	"camera_gestures": false,
	# The camera, in steps from the default view: turned left by CameraRig.TURN_STEP
	# each (0..7), tilted steeper by CameraRig.TILT_STEP each (-LOWER..STEEPER).
	# A cave (or a ravine, or a hill over the player) is shown in layers (see
	# ChunkStreamer update_cut): what stands in front of the player and over their head
	# dithered away more with each layer (CaveLayers, layer_alpha in common.gdshaderinc).
	# The other views, chosen by «cave_mode» (and «cave_view» before it), are gone
	# (decision 168): the keys are no longer read, so everyone has the layers.
	# The layers (test settings «Пещеры», indices of Choices.LAYER_FIRSTS, STRETCHES,
	# DENSITIES): how many slices in front of the player and levels over their head
	# count as the first, over how many the rest fades out, how much of a first is drawn.
	# The keys of the first ones replaced «layer_*_first» when they took values below 0.
	# The defaults (the user's pick, 2026-11-06): in front the first 2 over a stretch of
	# 2, above -2 over 4, the first ones drawn whole.
	"layer_front_from": 6,
	"layer_front_stretch": 1,
	"layer_above_from": 2,
	"layer_above_stretch": 3,
	"layer_density": 3,
	# Where the quarter that thins out starts (Choices.LAYER_LINES, index 10 = the feet;
	# by default two levels over them).
	"layer_line": 12,
	# How many slices behind the player thin out too (Choices.LAYER_BACKS): under a roof the
	# roof over the room's back is drawn over it (the user's ask, 2026-12-17).
	"layer_back": 4,
	# For the whole world (test settings «Пещеры»), how much darker each level under the
	# sea's surface gets (Choices.DEPTH_STEPS, 12 %).
	"cut_depth": 2,
	"camera_turn": 0,
	"camera_tilt": 0,
	# Which things lying near the player fly into the bag by themselves (see Gathering):
	# WorldActions.PICKUP_ALL, _KNOWN (what the bag has), _FOOD or _NONE.
	"pickup": 0,
	# They do so past the bag's weight limit too.
	"pickup_heavy": false,
	# The ids of things the pickup leaves lying in every mode («Не подбирать», marked by the bag's switch of
	# marks; backlog 2л.2): one list for every world. Never changed in place (DEFAULTS shares it): set anew.
	"pickup_skip": [],
	# The ids of the player's favourite things («Избранное», marked by the bag's switch of marks): a star on their
	# slots, first when the bag is sorted and in the palettes of the build and the farming modes
	# (WorkMode.liked_first). One list for every world; never changed in place.
	"favourites": [],
	# The switches of the bag's panel (BagSwitches, the owner's layout 2026-12-22). What its lock keeps in the bag:
	# nothing, the first row, the favourites, or both.
	"bag_lock": 3,
	# The player arranges the bag by hand: a tap on a second cell moves the chosen stack there, and nothing sorts it.
	"bag_manual": false,
	# The order the bag is sorted in (an index of Inventory.SORTS), and whether it keeps itself so: else things lie as
	# they were put (one carried to another cell by a finger turns it off).
	"bag_sort": 0,
	"bag_auto": true,
	# What «в хранилище» puts there: the chosen stack, all the bag from the nearest chest on, or each to its like.
	"bag_put": 0,
	# The types of storages (StoreTypes) the bag shows folded under their headings. Never changed in place.
	"bag_types_folded": [],
	# The rival of «Дуэль с ботом» picked (Duels.BOTS), the duels fought to their end with each and those won.
	"duel_bot": 0,
	"duel_bot_fought": [0, 0, 0],
	"duel_bot_won": [0, 0, 0],
	# The craft tab queues the parts a thing lacks before it, made from what is there
	# (Workshop.parts_plan; decision 217, the user's pick 2026-12-19: off by default).
	"craft_parts": false,
	# The right tool from the bag goes into the hand by itself, and the same kind follows one
	# that broke (AutoTool; backlog 2л.1, on by default).
	"auto_tool": true,
	# A bed reaped is sown again with seeds of its crop (ActionsFarm.resow; backlog 2и item 4,
	# on by default), told to the server (Protocol.RESOW).
	"resow": true,
	# The camera shakes when the body is hurt (see BodyFeedback).
	"shake": true,
	# How strong a fight's effects are (FightFx: the camera, streaks, arcs, sparks): off, soft, bright.
	"fight_fx": 1,
	# A game on this device stops under its pause menu when it goes to the background (Away;
	# the user's ask, 2026-12-15: on by default).
	"pause_away": true,
	# How much the phone buzzes (Vibration): off, only the important, the usual, all.
	"vibration": 3,
	# What the build mode does with a thing new from the bag let go or tapped (BuildMode,
	# the user's picks of 2026-11-26, 2А): 0 sets its ghost into the blueprint, built after
	# its blocks; 1 sets it down at once.
	"build_things": 0,
	# Whether a figure drawn in the build mode is fitted to uneven ground (BuildMode.levels, Plans.earthwork; the
	# user's picks of 2026-11-26 and 2026-12-22): 0 cuts into a slope and sets legs out of it, 1 takes the ground as it
	# lies.
	"build_level": 0,
	# Whether a room drawn in the build mode gets the ghost of a door of the bag in its wall on
	# the player's side (BuildBlueprint.room_door, Plans.room_door; backlog 2з item 3).
	"build_room_door": false,
	# Whether the build mode's auto build makes what the blueprint near lacks on the way
	# (BuildMode.make_lacking: into the craft queue at once, the work waits for it; backlog 2з
	# item 5, off by default).
	"build_make_lacking": false,
	# Volumes in steps of Volumes.STEPS (0 is off): the music, all the sounds, nature
	# (wind, rain, water, birds) and the interface among them.
	"music_volume": 3,
	"sound_volume": 4,
	"nature_volume": 5,
	"ui_volume": 3,
	# How often the music comes (Music.GAPS): rarely, sometimes, often.
	"music_often": 1,
	# The world made at the start (see WorldSetup and WorldGen.DEFAULT_SETTINGS).
	"world_seed": 20261018,
	"world_size": 1,
	"world_water": 1,
	"world_mountains": 1,
	"world_rivers": 1,
	"world_biomes": 1,
	# New worlds have few caves; worlds made before the setting keep theirs (1).
	"world_caves": 0,
	# New worlds have ranges, gorges, mesas and canyons (WorldGen relief 1); worlds made
	# before keep their domes and terraces (0). Not on «Новый мир».
	"world_relief": 1,
	# New worlds have climate zones (WorldGen climate 1); worlds made before keep one
	# warmth noise (0). Not on «Новый мир».
	"world_climate": 1,
	# New worlds have roomy smooth caves with grottos and sinkholes (WorldGen cave_shape 2);
	# worlds made before keep theirs (1 without those, 0 the old ones). Not on «Новый мир».
	"world_cave_shape": 2,
	# New worlds have the stage 2 landscape, wide biomes and big rivers (WorldGen
	# landscape 1); worlds made before keep theirs (0). Not on «Новый мир».
	"world_landscape": 1,
	# The slopes setting no longer counts (every world has the curved slopes, see
	# LandLayout.DEFAULT_SETTINGS); new worlds keep 1 so their folders are named as
	# before (WorldStore.world_dir). Not on «Новый мир».
	"world_slopes": 1,
	# New worlds have flat shores level with the water (WorldGen shores 1); worlds made
	# before keep theirs (0). Not on «Новый мир».
	"world_shores": 1,
	# New worlds have hillsides without one-column ridges sticking out of them (WorldGen
	# hillsides 1); worlds made before keep theirs (0). Not on «Новый мир».
	"world_hillsides": 1,
	# New worlds have climate biomes meeting in a band of patches, not on a line (WorldGen
	# edges 1); worlds made before keep theirs (0). Not on «Новый мир».
	"world_edges": 1,
	# New worlds have grounds that follow the biome more: moss in woods, clay by fresh water,
	# stone on steep mountainsides (WorldGen grounds 1); worlds made before keep theirs (0).
	"world_grounds": 1,
	# New worlds have rare far islands out in the open sea (WorldGen islands 1); worlds made
	# before keep their sea (0).
	"world_islands": 1,
	# New worlds have rivers with shallows by low banks and gentle valleys (WorldGen banks 1);
	# worlds made before keep their banks (0).
	"world_banks": 1,
	# New worlds have pools and mires all over their swamps, not only where a swamp lies at the
	# sea's level (WorldGen swamps 1); worlds made before keep their swamps (0).
	"world_swamps": 1,
	# New worlds have red rocks, salt flats and oases (WorldGen drylands 1); worlds made
	# before keep their biomes (0).
	"world_drylands": 1,
	# New worlds have rare springs of clean water in the woods (WorldGen springs 1); worlds made
	# before keep their land (0).
	"world_springs": 1,
	# New worlds have no posts nor slits a column or two wide on their cliffs, and clay in long patches in the
	# sand (WorldGen smooth 1); worlds made before keep their land (0).
	"world_smooth": 1,
	# New worlds have hot springs with level water (WorldGen pools 1); worlds made before keep theirs, in steps (0).
	"world_pools": 1,
	# New worlds have a net of rivers with tributaries, arms and deltas (WorldGen nets 1); worlds made before keep their
	# rivers (0).
	"world_nets": 1,
	# The biome a new world starts in («Старт» on «Новый мир», Biomes.start_number): 0 the meadow. Read by KnownBiomes.start.
	"world_start": 0,
	# Buildings outside anyone's land decay in a new world (Decay.on); kept by the world.
	"world_decay": 1,
	# Saved once the curved slopes became the default for new worlds, so a pick of the
	# blocky ones saved before that is taken back once (see load).
	"old_slopes_default": true,
	# Set once «Новый мир» makes grottos and sinkholes (cave shape 2): see SettingsStore.load.
	"grottos_default": true,
	# Saved once the light trees are on in every preset, «высокое» too: see SettingsStore.load.
	"light_trees_default": true,
	# Saved once «Предел FPS» has «ровно», 20, 40 and 45: an index saved before (none, 30, 60) is taken over (load).
	"fps_steps_default": true,
	# Saved once the maps leave out what matters little (map_hidden): kinds hidden before that are kept, these added (load).
	"map_hidden_default": true,
	## The bundles (or whole mods) a new world is made without, comma-separated ids
	## (everything found is on).
	"world_mods_off": "",
	# The saved worlds marked with a star in «Загрузить игру» (WorldList), the names of
	# their folders, comma-separated: shown first, and not deleted until the star is taken off.
	"favorite_worlds": "",
}
## How many values each setting that picks from a table has: one saved by a later build
## with more steps, or written by hand, falls back to the default instead of stopping
## apply() on an index out of range.
static func _index_limits() -> Dictionary:
	var volumes := Volumes.STEPS + 1
	return {"time_speed": TIME_SPEEDS.size(), "season_days": SEASON_DAYS.size(), "death_loss": Rules.DEATH_LOSSES.size(), "pixel_scale": PIXEL_SIZES.size(), "fps_limit": FPS_LIMITS.size(), "vsync": VSYNC_MODES.size(),
		"ui_size": Choices.UI_SIZES.size(), "control_size": Choices.CONTROL_SIZES.size(), "minimap_size": Choices.MAP_SIDES.size(), "camera_cross": 2, "window_mode": 3,
		"music_often": Choices.MUSIC_GAPS.size(), "pickup": RuleChoices.PICKUP_NONE + 1, "vibration": 4, "bag_lock": 4, "bag_sort": RuleChoices.SORTS.size(), "bag_put": 3, "build_things": 2, "build_level": 2, "shadow_quality": SHADOWS_VERY_HIGH + 1, "water_fx": 3, "fight_fx": 3, "crt": Crt.LOOKS.size(),
		"duel_bot": RuleChoices.DUEL_BOTS.size(), "soft_glow": Crt.SOFT_GLOWS.size(), "tilt_shift": TiltShift.LEVELS.size(),
		"units": 3, "clock_format": 3, "date_format": 5,
		"palette": Crt.PALETTES.size(), "retro_pixel": Crt.PIXELS.size(),
		"layer_front_from": Choices.LAYER_FIRSTS.size(), "layer_front_stretch": Choices.LAYER_STRETCHES.size(),
		"layer_above_from": Choices.LAYER_FIRSTS.size(), "layer_above_stretch": Choices.LAYER_STRETCHES.size(),
		"layer_density": Choices.LAYER_DENSITIES.size(), "layer_line": Choices.LAYER_LINES.size(),
		"layer_back": Choices.LAYER_BACKS.size(),
		"cut_depth": Choices.DEPTH_STEPS.size(),
		"music_volume": volumes, "sound_volume": volumes, "nature_volume": volumes, "ui_volume": volumes}


## Graphics quality presets, from the lightest to draw: the graphics settings each sets.
## Any other mix of them is «своё» (see quality). The FPS limit is not part of them.
const QUALITIES := [
	{"pixel_scale": 4, "shadow_quality": SHADOWS_OFF, "effects": false, "sun_rays": false, "light_trees": true,
		"fog": false, "water_fx": 0, "nature_fx": false, "body_fx": false, "heat_fx": false, "drops_fx": false},
	{"pixel_scale": 2, "shadow_quality": SHADOWS_LOW, "effects": true, "sun_rays": false, "light_trees": true,
		"fog": true, "water_fx": 1, "nature_fx": true, "body_fx": true, "heat_fx": false, "drops_fx": true},
	{"pixel_scale": 2, "shadow_quality": SHADOWS_HIGH, "effects": true, "sun_rays": true, "light_trees": true,
		"fog": true, "water_fx": 2, "nature_fx": true, "body_fx": true, "heat_fx": true, "drops_fx": true},
]
## Playtest clock: stopped, normal, or faster on top of the time speed setting.
const TIME_BOOSTS := [0.0, 1.0, 10.0, 100.0]
## What the T key switches to: a whole day in about 24 seconds.
const FAST_FORWARD := 100.0
## Playtest air, degrees (Clock.air_pin): the first, by itself, is the world's own; then
## frost and freezing, breath steam (AirEffects.BREATH_MILD), mild, warm, and the heat
## the haze over sand and the sea begins at (AirEffects.HAZE_FROM) and beyond.
## Playtest: the game days a stage of building decay takes (Rules.building_decay_days),
## 0 the world's or the server's own.
const DECAY_DAYS := [0.0, 1.0, 0.1]
const AIR_TEMPS := [RuleChoices.FREE_AIR, -30.0, -15.0, 0.0, 5.0, 15.0, 25.0, 30.0, 35.0, 45.0]
## Playtest wind (Clock.wind_pin): the first, by itself, is the weather's own; then calm, a
## breeze, a fresh wind, a gale and a blizzard's (the scale of Clock.WEATHERS' "wind").
const WIND_STRENGTHS := [-1.0, 0.0, 0.3, 0.8, 1.5, 2.5]
## Playtest wind direction (Clock.wind_dir_pin, where it blows to: 0 east, PI / 2 south): by
## itself, then the eight sides, clockwise from the north.
const WIND_DIRS := [RuleChoices.FREE_WIND_DIR, -PI / 2, -PI / 4, 0.0, PI / 4, PI / 2, 3 * PI / 4, PI, -3 * PI / 4]
## The playtest switches that go to the world's server (Protocol.CHEATS, src/server/cheats.gd),
## in a world of this device as on a server: the key on the wire, this page's field and
## how its value goes: as it is, `true` the opposite (a «no_…» switch), an Array the value
## at its index. Every field is one of TEST_SAVED, so «off» (`cheats_of(_test_defaults)`)
## sends each key back as the game comes. A new switch: its field, a row here, its key in
## Cheats.apply.
const CHEAT_SWITCHES := [["speed", "player_speed"], ["air", "air_jumps"], ["noclip", "noclip"], ["skill", "skill_rate"],
	["heavy", "no_overload", true], ["endless", "endless_resources"], ["hunger", "no_hunger", true], ["thirst", "no_thirst", true], ["illnesses", "no_illness", true],
	["fatigue", "no_fatigue", true], ["cold", "no_cold", true], ["falls", "no_fall_damage", true],
	["harm", "invulnerable", true], ["free_build", "free_build"], ["tool_wear", "tool_wear"],
	["instant_craft", "instant_craft"], ["free_items", "free_items"], ["animal_attacks", "animal_attacks"],
	["boost", "time_boost"], ["decay_days", "decay_days", DECAY_DAYS], ["air_temp", "air_temp", AIR_TEMPS],
	["wind", "wind_strength", WIND_STRENGTHS], ["wind_dir", "wind_dir", WIND_DIRS]]
## Those of the fields above that everyone on a server shares (its rules and its clock), the
## others being the player's own: on a server the page shows them as it has them (take_shared).
const SHARED := ["free_build", "tool_wear", "instant_craft", "free_items", "animal_attacks", "time_boost",
	"decay_days", "air_temp", "wind_strength", "wind_dir"]
## Playtest multipliers of the player's walking speed, for looking around the map.
const PLAYER_SPEEDS := [1.0, 2.0, 4.0, 8.0]
## Playtest multipliers of how fast the skills grow.
const SKILL_RATES := [1.0, 2.0, 20.0, 200.0]

var game
## Current values of the saved settings, by name (see DEFAULTS).
var values := {}
## The «Тестирование» buttons (the flask on the screen, the pause menu's row) are there:
## the easter egg of the main menu opens them (ten taps on the sparrow of the name).
## Not saved: every start of the game has them hidden again (an old «testing_unlocked»
## key of settings.cfg is no longer read, and the next save drops it); kept over the
## restarts of the scene (another world, a server joined or made), so static.
static var testing_unlocked := false
## The policy's version the consents were given to (docs/PRIVACY.md): a newer text of the
## policy takes them back, the player is asked again (asks_again).
const PRIVACY_VERSION := 3
## The player's consents of «Конфиденциальность» (the settings' «Другое», docs/PRIVACY.md):
## «Аналитика» shows the anonymous part of the journal (src/shared/log/journal.gd) in the
## settings' «Отладка», «Помощь в улучшении» (only with it) the details too. Saved apart from
## the settings (section "privacy"), so «По умолчанию» never takes them back; the developer
## mode gives both (set_testing).
var analytics := false
var improve := false
## When and by whom each was given: {"analytics": "2026-11-30 01:23:45 by player", …}.
var consent := {}
## The consent given to an older version of the policy that the main menu asks for anew (MenuPages): "improve" (both),
## "analytics" or "". Till it is answered nothing is allowed and the old record stays in the file.
var asks_again := ""
var _older_consent := {}
## Playtest switch: how many times faster the clock runs (0 stops it). Not saved.
var time_boost := 1.0
## Playtest switch: the air everywhere, an index into AIR_TEMPS (0: the world's own).
var air_temp := 0
## Playtest switch: an index into DECAY_DAYS (0: the world's own pace of building decay).
var decay_days := 0
var wind_strength := 0
var wind_dir := 0
## Playtest switch: the player's speed multiplier. Not saved.
var player_speed := 1.0
## Playtest switch: how many times faster the skills grow (SkillSet.rate). Not saved.
var skill_rate := 1.0
## Playtest switch: blocks are placed without taking them from the bag (digging still
## gives what it digs). Not saved.
var free_build := false
## Playtest: the stone and wooden tools the game has before crafting, into the bag.
## Playtest switch: jumps in the air too and for free, to climb out of deep caves. Not saved.
var air_jumps := false
## Playtest switch («Noclip»): the player walks through trunks, walls and everything else, on the highest ground
## under the head (Body.noclip), and never falls. Not saved.
var noclip := false
## Playtest switch: tools wear with use and break (decision 105; on by default since the
## balance pass, docs/balance/GAME_BALANCE_DESIGN.md; off to play without). Not saved.
var tool_wear := true
## Playtest switch: the hint under the pointer (on a touch screen, at a tap, for a few
## seconds) tells what the cell is and why the hand in use does or does not work it. Not
## saved.
var debug_tips := false
## Playtest switch: what the animals near have in mind, drawn over them (AiDebug; F4). Only
## in a single game and for a host of a server (Protocol.AI_DEBUG). Not saved.
var ai_debug := false
## Bots may be called to a table for cards (its window has a button for it, Protocol.CARD_BOT) and to a board for chess and draughts
## (a row of a new game, Protocol.BOARD_BEGIN).
var card_bots := false
## Playtest switch: under a sign's window, what the page did with the keys (SignWindow
## KEYS_LOG: the element that has them, the last keys, input and focus). Not saved.
var keys_log := false
## Playtest switch: the level buttons look at any level, not only a few around the
## player (see ChunkStreamer.view_range). Not saved.
var free_view := false
## Playtest switch: the first-person view, turned by swipes (CameraRig.first_person,
## LookSwipe). Not saved.
var first_person := false
## Playtest switch: the perspective view (CameraRig.orbit_fov), an index of
## CameraRig.ORBIT_FOVS (0 off). Not saved but with «Сохранить» of «Тестирование».
var perspective := 0
## Playtest switch: weight past the bag's limit does not slow the character, stop
## their jumps or their recovery (Inventory.heavy off). Not saved.
var no_overload := false
## Playtest switch: what is spent (eaten, drunk, built, crafted, burnt, shot, worn down) stays
## in the bag (Inventory.endless, Cheats.apply). Not saved.
var endless_resources := false
## Playtest switch: crafting takes no time (Workshop: a job a frame). Not saved.
var instant_craft := false
## Playtest switch: the craft tab shows every recipe, and «получить» gives the chosen
## one's thing for nothing (Rules.free_items, Workshop.give_free); turned on, the bag
## gets one of every thing (Workshop.give_all). Not saved.
var free_items := false
## Playtest switch: the animals that bite go for the people (Rules.animal_attacks,
## Wildlife._fights). Not saved.
var animal_attacks := true
## Playtest switch: satiety does not fall (Vitals.hunger off). Not saved.
var no_hunger := false
## Playtest switch: the body does not tire (Vitals.fatigue off: energy stays, work and swimming cost no stamina). Not saved.
var no_fatigue := false
## Playtest switch: water does not fall (Vitals.thirst off). Not saved.
var no_thirst := false
## Playtest switch: nothing makes one ill (Vitals.illnesses off). Not saved.
var no_illness := false
## Playtest switch: the body feels no cold or heat (Vitals.cold off). Not saved.
var no_cold := false
## Playtest switch: falls do not hurt (Vitals.falls off). Not saved.
var no_fall_damage := false
## Playtest switch: health never goes down (Vitals.harm off). Not saved.
var invulnerable := false
## The test mod asked of the server and not come yet: 1 on, 0 off, -1 nothing asked; when.
const TEST_MOD_WAIT := 10.0
var _test_mod_asked := -1
var _test_mod_asked_at := 0
## Playtest switch: the death screen also offers to come back where the character
## fell. Not saved.
var revive_at_death := false
## Sides of the sun's shadow map to compare on a phone (the map is drawn again every
## frame the sun casts shadows). The engine's default is 4096; at 16 pixels a world unit
## 2048 shows the same shadows with a quarter of its texels; 1024, about a texel a pixel on
## a phone's screen, draws their edges a little softer; 512 (optimization row 26) is there to measure on phones.
const SHADOW_MAPS := [512, 1024, 2048, 4096]
## Playtest switch: the side of the sun's shadow map, an index into SHADOW_MAPS, from
## default_shadow_map. Not saved.
var shadow_map := default_shadow_map()
## The step of «Качество теней» key «Тени» (G) turns the shadows back on at (toggle_shadows).
var shadows_back := SHADOWS_HIGH
## The playtest switches as they come (TEST_SAVED), and as last saved ({} when never).
var _test_defaults := {}
var _test_saved := {}
## The full screen last asked for in the browser, and when (see fullscreen).
var _fullscreen_wanted := false
var _fullscreen_asked := -100000
## How long the browser is given to fill the screen before a refusal is told, in seconds;
## past the 1.5 s fullscreen() trusts the wish for.
const FULLSCREEN_WAIT := 2.0


func _init(g) -> void:
	game = g
	values = DEFAULTS.duplicate()
	for k: String in TEST_SAVED:
		_test_defaults[k] = get(k)


## The sun's shadow map a game starts with: 1024 on a phone or a tablet (its browser or the
## app, as CameraRig.turns), 2048 elsewhere. A dense wood's tree shadows filled a phone's 2048
## map at a cost of the frame's whole headroom (the user's phone's browser, 2026-12-02: 47-50
## FPS at 2048, 59-60 at 1024). Sky.SOFT_SIDE keeps its overcast as a desktop's.
static func default_shadow_map() -> int:
	return 1 if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") else 2


## The side of the sun's shadow map drawn now: the playtest switch's (shadow_map, the device's by default), at
## least VERY_HIGH_MAP on «очень высокое».
func sun_map() -> int:
	return map_side(shadow_map, values.shadow_quality)


## The side of the sun's shadow map drawn for playtest switch `map` (an index into SHADOW_MAPS) at step `quality`
## of «Качество теней».
static func map_side(map: int, quality: int) -> int:
	var side: int = SHADOW_MAPS[map]
	return maxi(side, VERY_HIGH_MAP) if quality >= SHADOWS_VERY_HIGH else side


## The step of «Качество теней» the switches before it come to (settings saved before 2026-12-11): «Тени»
## `shadows`, the fires' shadows `fire` (0 none, 1 drawn, 2 real, 3 mixed) and «реалистичные» `all`. Fires' shadows
## off under the sun's ones read as drawn, «mixed» as real.
static func old_shadow_quality(shadows: bool, fire: int, all: bool) -> int:
	if not shadows:
		return SHADOWS_OFF
	if fire < 2:
		return SHADOWS_LOW
	return SHADOWS_HIGH if all else SHADOWS_MEDIUM


func time_speed() -> float:
	return TIME_SPEEDS[values.time_speed]


## Days a season lasts in a world of this device (SEASON_DAYS).
func season_days() -> float:
	return SEASON_DAYS[values.season_days]


## What a death takes in a world of this device (Rules.death_loss).
func death_loss() -> String:
	return Rules.DEATH_LOSSES[values.death_loss]


func pixel_size() -> float:
	return PIXEL_SIZES[values.pixel_scale]


## The pixel the view is drawn with: the scale setting's (pixel_size), which two fingers pinched step too
## (CameraRig.zoom_by).
func view_pixel() -> float:
	return pixel_size()


## The layers' steps in cells (see CaveLayers): front first, front stretch, above
## first, above stretch.
func layer_fade() -> Vector4i:
	return Vector4i(Choices.LAYER_FIRSTS[values.layer_front_from], Choices.LAYER_STRETCHES[values.layer_front_stretch],
		Choices.LAYER_FIRSTS[values.layer_above_from], Choices.LAYER_STRETCHES[values.layer_above_stretch])


func layer_density() -> float:
	return Choices.LAYER_DENSITIES[values.layer_density]


func layer_line() -> int:
	return Choices.LAYER_LINES[values.layer_line]


## How many slices behind the player the view in layers thins out too.
func layer_back() -> int:
	return Choices.LAYER_BACKS[values.layer_back]


## How much darker each level under the sea's surface gets, down to black.
func cut_depth() -> float:
	return Choices.DEPTH_STEPS[values.cut_depth]


## The graphics quality preset the settings match (an index into QUALITIES), the one
## past them for «Авто», or -1 when they were set by hand to a mix of their own.
func quality() -> int:
	if values.auto_quality:
		return QUALITIES.size()
	for i in QUALITIES.size():
		var q: Dictionary = QUALITIES[i]
		if q.keys().all(func(k: String) -> bool: return values[k] == q[k]):
			return i
	return -1


## Whether every survival switch is as the game comes (SURVIVAL).
func survival_on() -> bool:
	for k: String in SURVIVAL:
		if get(k) != SURVIVAL[k]:
			return false
	return true


## The folders' names of the worlds starred in «Загрузить игру» (see favorite_worlds).
func favorite_worlds() -> Array:
	return Array(str(values.favorite_worlds).split(",", false))


## The bundles switched off for new worlds (a mod's id in the settings stands for all
## its bundles).
func mods_off() -> Array:
	return Mods.expand(Array(str(values.world_mods_off).split(",", false)))


## The bundles switched on for new worlds, before their needs are looked at.
func world_mods_on() -> Array:
	var off := mods_off()
	return Mods.all().filter(func(b: String) -> bool: return Mods.mod_of(b) == "core" or not b in off)


## The bundles a new world is made with: every bundle found, less the ones switched off
## on «Новый мир» and the ones left without what they need (see Mods.resolve), in load
## order.
func world_mods() -> Array:
	return Mods.resolve(world_mods_on()).order


## The world settings for WorldGen: size, water, mountains, rivers, biomes, caves, relief,
## climate, cave_shape, landscape, slopes, shores, hillsides, edges, grounds, islands, banks,
## swamps, drylands, springs, smooth, start.
func world_options() -> Dictionary:
	var out := {}
	for k in WorldOptions.SETTING_KEYS:
		out[k] = values["world_" + k]
	out.start = load(KNOWN_BIOMES).start(self)
	return out


## Gives `hud` the interface and touch controls sizes of `settings`; whether they changed
## (the HUD is then to be fitted again). Main calls it as soon as the HUD is made, before
## the first fit: the main menu takes the HUD's scale, and apply() runs only once a world
## starts, so the menu came up at «обычный» after every start and every exit from a world.
static func size_hud(hud: Node, settings: Dictionary) -> bool:
	if hud.ui_size == settings.ui_size and hud.control_size == settings.control_size:
		return false
	hud.ui_size = settings.ui_size
	hud.control_size = settings.control_size
	return true


func _note(text: String) -> void:
	if game.hud != null:
		game.hud.toast(text)
	else:
		Journal.info("ui", text)


## One setting's value (see DEFAULTS), or `default` when it has none.
func value(key: String, default: Variant = null) -> Variant:
	return values.get(key, default)

