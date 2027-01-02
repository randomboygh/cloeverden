extends Node3D
## The player on the screen: the body (Body, src/shared: walking, jumping, swimming, ice)
## moved every frame from the node's `position`, the middle of the feet in world units,
## and the sprite drawn there, turned the way it moves or works, with the animation of
## what it does.

const Body := preload("res://src/shared/game/player/body.gd")
const Items := preload("res://src/shared/content/items.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Flinch := preload("res://src/client/common/flinch.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const SpriteShader := preload("res://shaders/sprite.gdshader")
const XrayShader := preload("res://shaders/sprite_xray.gdshader")
const UnderwaterShader := preload("res://shaders/sprite_water.gdshader")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const FishingLine := preload("res://src/client/view/models/fishing_line.gd")
const CastNet := preload("res://src/client/view/models/cast_net.gd")
const KiteView := preload("res://src/client/view/models/kite_view.gd")
## What the torch in hand throws a real shadow of: all but the player holding it and the sun's own casters (and the
## grass's but on «очень высокое»: PixelView.plant_casters, Sky._update_torch).
const TORCH_CASTERS := 0xFFFFF & ~(PixelView.LAYER_PLAYER | PixelView.LAYER_SUN_CASTER | PixelView.LAYER_PLANT_CASTER
	| PixelView.LAYERS_REACH)
## The warm light of a flame in hand; a light of another colour (Items.light_tint) shines in its own (light_of).
const TORCH_COLOR := Color(1.0, 0.55, 0.25)
const Boats := preload("res://src/client/view/models/boats.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")

const CELL := WorldData.CELL
## The culling margin of the body's pictures over the shear of its height (see _fit_cull),
## in world units, and the steps it grows by.
const CULL_MARGIN := 8.0
const CULL_STEP := 8.0
## The body's height in cells (see Body).
const HEIGHT := Body.HEIGHT
## Colour of the line of ripples round the body where it goes into water, and into the
## murky water of a swamp; the tint of the body under it in clear water and in a
## swamp's, shallow and deep (water.gdshader's).
const FOAM_RIPPLE := Color(0.85, 0.93, 0.92)
const MURKY_RIPPLE := Color(0.62, 0.65, 0.5)
const CLEAR_TINT := [Color(0.36, 0.62, 0.6), Color(0.13, 0.29, 0.42)]
const SWAMP_TINT := [Color(0.37, 0.43, 0.25), Color(0.2, 0.26, 0.16)]
## How much of the water's colour the body under it takes, a texel row under the
## surface (sprite_water.gdshader `murky`): the olive of a swamp is near the colour of
## skin and cloth, so the body in its shallow water takes more of it to look sunk in.
const CLEAR_SHARE := 0.45
const SWAMP_SHARE := 0.68
## The shortest a work plays, in seconds, so quick placing still shows.
const MIN_WORK := 0.2
## How many sheets of looks and things held are kept, so changing hands back and forth
## takes no building.
const SHEETS_KEPT := 6
## Seconds the walk's pace takes to follow the speed the body really goes at (see gait).
const GAIT_EASE := 0.12
## The slowest the legs go while pushed on, a share of the walk at Body.SPEED: pushing
## against a wall still marches in place, slowly.
const GAIT_LEAST := 0.25
## The fastest, a share of the walk at Body.SPEED: a jump of the position (the server
## setting it right, a teleport) does not spin the legs.
const GAIT_MOST := 2.0

## How the body moves (its `world` is set when the world is made).
var body := Body.new()
## The performance statistics (PerfPanel), told when a new sheet is sent to the renderer.
var perf
## Which way the body faces, one of SpriteSheet.COMPASS; set by the last movement.
var facing := "s"
## The animation playing and how long it has, in seconds of animation time.
var anim := "idle"
var anim_time := 0.0
## The pace the walk or swim plays at, in cells a second: the ground the body really
## covered (a slope, snow, the wind, a load, the stick half pushed, a wall in the way, a
## remote player's steps between updates), smoothed over GAIT_EASE so a jolt of the
## network or of one long frame does not jerk the legs.
var gait := 0.0
## Whether the body goes on by its own push, how fast it sinks (world units a second, eased) and where it was the last step.
var _going := false
var _sinks := 0.0
var _last_y := 0.0
## A diver sinking faster than this turns head down.
const SINKS := 0.4
## How far over a diver's feet the surface is taken to be for its picture: over all of it.
const SUNK := 10.0
## How far the figure is drawn aside along the ground now (world units, across the way it
## goes, CameraRig._reel: reeling after strong drink); the body stays where it is.
var reel := Vector3.ZERO
## Layers of the look, bottom up (see Figure): naked in a loincloth, then what is worn
## (dress).
var look: Array = Figure.dressed({})
## The colours of the character's looks (Looks; Figure.paint), {} for the default.
var looks := {}
## What is worn (Inventory.gear) and its dyes (Inventory.gear_dye), for the colours of
## the clothes (Figure.paint).
var _gear := {}
var _dyes := {}
## What the hands hold and which one is in use (see Figure).
var held := {"left": {}, "right": {}, "active": "right"}
## The work playing (one of player.yaml `works`, "" none), how long it lasts and
## how far it has got, in seconds.
var work_kind := "":
	set(kind):
		if work_kind == THROW and kind != THROW:
			_end_throw()
		work_kind = kind
var work_length := 0.0
## The animation the work is played by: its own, or one of player.yaml `swings`, taken at random for each blow.
var swing := ""
## The one a blade held on is raised for (draw_pose): the blow that follows is that one ("" none).
var _raised := ""
## How many works were started, and where the last was turned to (INF for none): the
## server tells the other players of them (Protocol.INPUT, PEOPLE).
var work_n := 0
var work_at := Vector3.INF
var _work_time := 0.0
## Seconds the work's picture stands still as its blow lands (hold_work).
var _work_hold := 0.0
## A thing thrown out of the bag (throw) is swung by the work THROW and leaves the hand as its frame LOOSE, the
## strike, shows. The few frames of the figure with that thing in its hand (Figure.first) are built first, THROW_STEPS a
## frame (_throw_build, the body standing turned to the throw meanwhile), then shown while the work plays
## (_throw_sheet); `_loosed` is called as the thing leaves the hand, with where the hand is.
const THROW := "throw"
const LOOSE := 3
const THROW_STEPS := 2
const LOOSE_AHEAD := 12.0
const LOOSE_ASIDE := 9.0
var _throw_build = null
var _throw_sheet: SpriteSheet = null
var _loosed := Callable()
## The sheet being built for a new look (see _redraw) and the sheets built, by look.
var _build = null
var _build_key := ""
var _sheets := {}
## The frame build_step last ran in: place_sprite steps the sheet only where nothing did.
var _built_frame := -1
## The sheet shown, and that of the look and of what the hands hold: the same one but while a throw's few frames play.
var sheet: SpriteSheet
var whole: SpriteSheet
var sprite: MeshInstance3D
## The same sprite drawn as a silhouette where walls or crowns hide the player.
var xray: MeshInstance3D
## Whether that silhouette is drawn: of the player's own figure alone (Others), another's would show them through walls.
var silhouette := true
## The part of the sprite under the water, tinted, drawn over the water.
var underwater: MeshInstance3D
## Whether the figure is drawn (set_drawn): not in the first-person view.
var drawn := true
## The way the first-person view looks over the ground (CameraRig.look_by), which the
## body faces whichever way it walks; ZERO out of it.
var look_way := Vector2.ZERO
## Whether a shield held is raised before the body (`guard`), and the way it is held (the foe), ZERO: as the body goes.
var guarding := false
var guard_way := Vector2.ZERO
## The light round the player in the dark: a faint glow of their own, or a torch's
## when they hold one (see sky.gd).
var torch: OmniLight3D
## A thing held gives light (Character.light_held), set by sky.gd.
var torch_lit := false
## How high over the feet the light is, in world units: HAND_TOP, as high as a light held up
## can be in a house two cells tall (a wall's door) and burn under the roof, not in it,
## whatever the hands hold. At the flame a lantern's light hung at the knee, under the top of
## a step a level up (half a unit), which it left dark to a straight edge (2026-12-05).
var torch_height := HAND_TOP
const HAND_TOP := 0.75
## How far to the side of the body the light is, in world units along PixelView.right:
## at the flame of what the hands hold (flames_at), never farther than HAND_SIDE.
var torch_side := 0.0
const HAND_SIDE := 0.5
## How far ahead of the feet, towards the viewer, the light is held.
const TORCH_AHEAD := 0.3
## How slowly the light follows the hand, in seconds (the time it takes ~2/3 of the way):
## a step's swing is some 0.3 s, so it moves the light a fifth as much (_hold_torch).
const TORCH_STEADY := 0.5
## The time animated since the light was last placed, in seconds (animate): the light
## keeps the pace of the hand it follows.
var _torch_dt := 0.0
## The body sleeps (Vitals.asleep, set by Main each frame): it lies on its side (the
## `sleep` animation, see Figure), a little towards the viewer so it lies on what it
## sleeps on rather than over its back half, with little letters "z" rising over it
## (`snore`, see _snore).
var asleep := false
## The body lies dead (Character.is_dead, set by Main each frame): it lies as asleep,
## without the letters "z", until the player comes back (DeathScreen).
var dead := false
## The deaths' animations (player.yaml), one picked at random at each death: sat down,
## lay down and died; fell on the back; fell face down (the user's pick, 2026-11-30). Played
## once, the last frame held; in water the body lies as asleep.
const DEATHS := ["die_sit", "die_back", "die_face"]
## Microseconds a frame gives to building the sheet of the falls (build_step).
const FALLS_US := 8000
## Whether this figure plays them (its sheet has their columns, Figure.falls): the
## player's own; others are gone at death.
var may_die := true
## The death animation played at the next death instead of one at random ("" none): the
## shots and the tests.
var death_force := ""
## Whether the body was seen alive: one already dead when first drawn (a world left dead)
## lies at once, without the fall.
var _seen_alive := false
## How much of the dead body is gone, 0..1 (DeathFx: the dust and the flowers take it;
## sprite.gdshader `dissolve`).
var dissolve := 0.0
var _dissolve_set := 0.0
## The letters "z" over a sleeper: each rises from the head, drifting aside, small, then
## larger, then a capital, and fades, one after another (as 💤).
var snore: Array[Sprite3D] = []
## The way the head of the bed the body sleeps in lies (Placed.head_of, set by Main),
## zero when it sleeps on the ground: in a bed it lies along it, the head to its head;
## on the ground on its side, the head to the screen's left.
var bed_head := Vector2i.ZERO
## Asleep in a tent (Placed.shelter_at): the figure is hidden under its canvas, only the
## letters "z" rise over it (set by Main each frame).
var sheltered := false
## How far towards the viewer a sleeping body is drawn, in cells: lying across the
## screen, and lying along it (head up or down, its frame taller).
const LYING_FORWARD := 0.8
const LYING_ALONG_FORWARD := 1.0
## A sleeper's outline is not seen through what lies so near before them (world units): their cat on the bed.
const CAT_NEAR := 0.4
## How far over its feet a sitting body is drawn, in cells: afloat, up onto the bench of its
## vessel (Boats.bench_high, the feet are on the water); set by its owner (Main, Others). On
## the ground and on a seat (Placed.sit_spot) it sits where its feet are, never nearer the
## viewer: what is drawn in front of it is by depth alone.
var sit_high := 0.0
## How many pixels higher one sits on a bench than on the ground (PlayerArt.SEAT).
const BENCH_UP := 2.0
## How much nearer the camera than a stump a figure standing on the stump's top is drawn (world units of
## depth, over the trees' DEPTH_TIE, tree_volume.gdshader).
const STUMP_LIFT := 0.06
## The depth the figure is drawn nearer by now (place_sprite).
var _lift := 0.0
var _lay := false
## The seconds a letter "z" takes to rise and fade; SNORE_LETTERS are in the air at once.
const SNORE_TIME := 2.7
const SNORE_LETTERS := 3
## The letter "z" small, larger and largest: "o" its pale blue pixels, a dark line under it.
const SNORE_SHAPES := [
	["oooo", "..o.", ".o..", "oooo"],
	["ooooo", "...o.", "..o..", ".o...", "ooooo"],
	["oooooo", "....o.", "...o..", "..o...", ".o....", "oooooo"],
]
const SNORE_INK := Color(0.72, 0.84, 1.0)
const SNORE_EDGE := Color(0.13, 0.14, 0.24)
static var _snore_textures: Array[Texture2D] = []
## The little notes over a player who plays an instrument (Music, seen by everyone near):
## one rises from beside the head at each note heard (`tune_up`, Instruments), or every
## TUNE_EVERY seconds while the figure plays (a `play_` gesture) and none came (sound off
## or not yet tapped). Each rises and sways over TUNE_TIME, fading; a pool of TUNES.
var tunes: Array[Sprite3D] = []
## How much higher than the head the notes start, world units: over the name of another
## player (Others).
var tune_high := 0.0
## When each of `tunes` rose (_tune_clock seconds, -1 at rest) and the side it sways to.
var _tune_from: Array[float] = []
var _tune_side: Array[float] = []
var _tune_last := -100.0
var _tune_next := 0
var _tune_count := 0
## The figure's own clock the notes go by (seconds animated, `animate`).
var _tune_clock := 0.0
const TUNES := 4
const TUNE_TIME := 1.8
const TUNE_EVERY := 0.6
## The fewest seconds between two notes rising: a quick melody does not pour them out.
const TUNE_GAP := 0.25
## A note ♪ and two joined ♫: "o" the ink, a dark outline round it.
const TUNE_SHAPES := [
	["..o..", "..oo.", "..o.o", "..o.o", "..o..", ".oo..", "ooo..", ".o..."],
	["..oooooo", "..oooooo", "..o....o", "..o....o", ".oo...oo", "ooo..ooo", ".o....o."],
]
## The inks the notes come in, one after another: warm yellow, pink, pale green.
const TUNE_INKS := [Color(1.0, 0.86, 0.42), Color(1.0, 0.66, 0.78), Color(0.66, 0.94, 0.62)]
static var _tune_textures: Array[Texture2D] = []
## The beats gone of the music heard where the figure dances (Instruments.dance_beat), -1 for none: set every frame.
var dance_beat := -1.0
## Where the hands are on the rope of a zip line (world units) while it hangs on one (ZipRide, Others), INF for not; and how
## many pixels over the feet the hands of that frame are (player.yaml `dance_hang`).
var hang_at := Vector3.INF
const HANG_PIXELS := 24.0
## The gesture the figure makes (Gestures.LIST name, "" none; set_gesture): it plays its
## animation standing still, its icon over the head for Gestures.ICON_TIME seconds.
var gesture := ""
var _gesture_from := 0.0
var gesture_icon: Sprite3D
## How high over the body's height (Body.HEIGHT) the icon of a gesture hangs, world
## units: just over the head, over the name of another player (Others).
var gesture_icon_high := 0.425
## A thought over the head (think): the walk by itself to a point far off looks for its way (MarkerWalk; another player's is
## told as Gestures.THINK). Two puffs rise from the head, then the cloud, a picture every THOUGHT_COME seconds; its dots come
## one by one, THOUGHT_DOT seconds each, all three stay as long again, and so round after round while it is thought over,
## one round at least; it fades over the last THOUGHT_FADE seconds. By the figure's own clock (_tune_clock): from when, till
## when; how light the cloud is. Made the first time it is wanted.
var thought: Sprite3D
var _thought_from := -1.0
var _thought_till := -1.0
var _thought_glow := 1.0
const THOUGHT_COME := 0.08
const THOUGHT_DOT := 0.3
const THOUGHT_FADE := 0.25
## How light the cloud is in the dead of night (1 by day): paper white, it would glare in the dark (as YardMarks.NIGHT_GLOW).
const THOUGHT_NIGHT := 0.86
## Where the middle of the picture is, in pixels: right of the head's middle and up from the top of the hair (HAIR pixels
## over the feet) or of the name (name_top), whichever is drawn higher.
const THOUGHT_AT := Vector2(6.0, 7.0)
const HAIR := 17.0
## How high over the feet the top of the name is (world units, Others), 0 for none: one's own figure, a shape in the dark.
var name_top := 0.0
## The picture whole in the letters of _picture, 1 2 3 the dots; and the first of its rows that shows in each of the
## pictures before the first dot: the lower puff, both, the cloud over them.
const THOUGHT_SHAPE := [
	"......kkkk......",
	"..kkkkwwwwkkk...",
	".kwwwwwwwwwwwk..",
	"kwwwwwwwwwwwwwk.",
	"kww11ww22ww33wwk",
	"kww11ww22ww33wpk",
	".kwwwwwwwwwwwpk.",
	".kpppkppppkpppk.",
	"..kkk.kkkk.kkk..",
	"................",
	"......kk........",
	".....kwwk.......",
	"......kk........",
	"....k...........",
	"...kwk..........",
	"....k...........",
]
const THOUGHT_COMES := [13, 9, 0]
static var _thought_textures: Array[Texture2D] = []
## Why the player this figure draws does not look at the game (Presence.STATES: "idle",
## "hidden", "menu", "typing"; "" looks; set_away), since when (ServerTime.now seconds):
## small clouds go round the head over a window ("menu"), three dots wave over the name
## while a line is written ("typing"); one left alone ("idle", since their last key) or
## gone from the game ("hidden") fades the longer they are (away_fade), the time under the
## name (Others). The clouds and dots are made the first time they are wanted.
var away := ""
var away_since := 0.0
var _away_parts: Array[Sprite3D] = []
## How much of the figure is left out as it comes into sight or goes out of it, 0 (none) to 1 (all of it) (Others).
var unseen := 0.0
## Whether what hangs over the head is left out: the notes, the letters of sleep, the icon of a gesture, a thought, the
## clouds and the dots of `away`. They show through walls, and another player behind one is not to be found by them (Others).
var marks_off := false
## Seconds since a blow met the body (take_blow; INF none), which way along the screen it goes from it and how strong.
var _blow_time := INF
var _blow_side := 1.0
var _blow_power := 0.0
## Till when it is white all over (whiten; Flinch.clock).
var _white_till := -INF
## How much of the figure is left out now (sprite.gdshader `fade`, away_fade, unseen), as last set.
var _fade_set := 0.0
## The least share of the figure left to one long gone from the game, and the seconds in
## which what is above it falls to about a third (a fifth gone by the second minute).
const FADE_MOST := 0.7
const FADE_TIME := 180.0
## The clouds' round: how far out from the head's middle and up and down, world pixels,
## and the seconds of one round; the dots' wave, seconds.
const CLOUDS_WIDE := 10.0
const CLOUDS_HIGH := 2.5
const CLOUDS_ROUND := 4.0
const DOTS_WAVE := 1.2
## A cloud behind the head is set back this far from the camera, so the head hides it.
const CLOUD_BEHIND := 0.4
## How far under the top of the body the head's middle is, world pixels.
const HEAD_DOWN := 1.0
## The float of the figure's fishing line on the water (Character.line; INF none):
## while it is out, the figure stands turned to it with the rod held out (the animation
## `rod`) and the line is drawn (FishingLine); `line_bite` while a fish
## bites, the float pulled under; `line_float` which float it is (Character.line_float).
var line_at := Vector3.INF
## The weapon in the hand in use drawn (WeaponAim; another's by Protocol.DRAWING): the share of its draw (0..1;
## below 0 not drawn) and the point it is aimed at (INF: the way the body faces). The figure holds the pose of its
## work (an arrow drawn to the cheek, a sling swung, a spear drawn back, a blade raised) while it stands.
var draw_pose := -1.0
var draw_at := Vector3.INF
## Whether what is drawn burns (a fire arrow, an item's `shot.burning`).
var shot_burns := false
var line_bite := false
var line_float := 1
var fishing_line: MeshInstance3D
## How the cast net thrown to `line_at` looks (Hands.net_look), {} while a rod's line or nothing is there; the net itself, made
## at the first throw.
var net_look := {}
var cast_net: CastNet
## The wind the kite in the hand in use feels (Clock.storm_wind where the figure stands, 0
## under a roof), and where it blows to (Clock.wind_dir), set by Main and Others; the kite
## itself is the hand's look's `kite` (Hands.look), flown by KiteView.
var kite_air := 0.0
var kite_to := Vector2.ZERO
## Whether its kite is launched (Character.kite_up; else wound on the reel, not drawn), and
## the dye its cloth is dyed with ("" its own colours).
var kite_up := false
var kite_dye := ""
var kite_view: Node3D
## How high the hand that flies a kite is over the feet, in world units, where the frame does not tell (_reel_at).
const KITE_HAND := 0.6
## Where the tip of the rod held out is from the feet: so far ahead towards the float and so
## high, in world units.
const ROD_AHEAD := 0.75
const ROD_HIGH := 1.05
## Seconds of a pull at the rope of a cast net.
const NET_PULL := 0.5
## Where the head of an arrow drawn is when the frame shows none (shot_head): ahead of the body and over the feet (world
## units).
const HEAD_AHEAD := 0.35
const HEAD_HIGH := 0.75
## The share of a draw from which the figure shows the weapon drawn to the full (a bow's third frame).
const DRAWN_FROM := 0.35
## Where the flames of the lights held burn, in world units, one a hand that holds
## one: the brightest pixel of what the hand holds in the frame shown
## (SpriteSheet.spots); empty when none shows.
var flames_at: Array = []
## Whether each of flames_at is held behind the body, so the body hides it.
var flames_behind: Array = []
## The vessel the body sits in (Character.riding; others' from PEOPLE), "" none: afloat it
## sits still in it, drawn whole over the water (the vessel is the Boats view's).
var riding := ""
## The figure (a Player) on whose back this one is carried (Carries), null for none; set by its owner (Main, Others). It
## stands where that one does, faces its way and goes up and down with its steps (ride, RIDE_BOB), its own legs still,
## RIDE_UP pixels higher and by RIDE_BACK aside, away from where they face: behind it as they face the viewer, before it
## as they face away.
var mount = null
const RIDE_UP := 6.0
const RIDE_BACK := {"s": 0.0, "se": -3.0, "e": -4.0, "ne": -3.0, "n": 0.0, "nw": 3.0, "w": 4.0, "sw": 3.0}
## How many pixels lower than standing (-1: higher) the one carried is in each frame of its carrier's walk: as the carrier's own head
## (tests/unit/player/carries_test.gd holds it against the drawing).
const RIDE_BOB := [0, -1, 0, -1]
## How much nearer the camera than its carrier it is drawn, seen from behind (as STUMP_LIFT; as much farther from the front):
## so little that the one in front throws no shadow of the sun on the other.
const RIDE_LIFT := 0.015
## How it sits on an animal it rides (Horseback), [] for one on foot: [the way both go on the screen ("n", "s", "e", "w"), how
## many pixels up from the ground, how many to the right, whether at a gallop], and on a cart how far it is from where it
## stands to the seat (a Vector3 in the world); so much nearer the camera than the animal.
var seat: Array = []
## How much nearer the camera still it is drawn there, as the animal is over rising ground (Creatures.rider_lift).
var seat_lift := 0.0
const SEAT_LIFT := 0.01
## Another is on this figure's back (Others): its silhouette through what hides it is left out, else it shows over them.
var bears := false
## Whether it sits at the oars (the rower, ActionsBoat seat 0), not carried behind.
var rowing := true
## The strokes its vessel has rowed (Boats.phase_of): the `row` and `paddle` frames go by
## it, as fast as the vessel goes.
var row_phase := 0.0
## A leap off a vessel (leap_from): the figure is drawn flying from where it sat to where
## the body is now in LEAP_TIME seconds, LEAP_HIGH cells over the straight way at its
## middle, in the jump's frames; the body is there already.
const LEAP_TIME := 0.45
const LEAP_HIGH := 0.9
var _leap_from := Vector3.INF
var _leap_time := 0.0


## Shows the figure, or (the first-person view, CameraRig.first_person) leaves only its
## shadow.
func set_drawn(on: bool) -> void:
	drawn = on
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	xray.visible = on and silhouette
	underwater.visible = underwater.visible and on


func _ready() -> void:
	sheet = Figure.sheet(look, held)
	whole = sheet
	_sheets[str(look) + str(held)] = sheet
	var tex := sheet.texture
	var mesh := PixelView.sprite_mesh(sheet.frame_size.x, sheet.frame_size.y)
	sprite = MeshInstance3D.new()
	sprite.mesh = mesh
	sprite.material_override = sprite_material(SpriteShader, tex)
	sprite.extra_cull_margin = CULL_MARGIN
	# Placed by place_sprite() on whole pixels, not by the body's position.
	sprite.top_level = true
	sprite.layers = PixelView.LAYER_PLAYER
	add_child(sprite)
	xray = MeshInstance3D.new()
	xray.mesh = mesh
	xray.material_override = sprite_material(XrayShader, tex)
	xray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	xray.extra_cull_margin = CULL_MARGIN
	xray.top_level = true
	add_child(xray)
	underwater = MeshInstance3D.new()
	underwater.mesh = mesh
	underwater.material_override = sprite_material(UnderwaterShader, tex)
	# After the water, which is drawn at priority 0.
	underwater.material_override.render_priority = 1
	Figure.paint(sprite.material_override, looks, _gear, _dyes)
	Figure.paint(underwater.material_override, looks, _gear, _dyes)
	underwater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	underwater.extra_cull_margin = CULL_MARGIN
	underwater.top_level = true
	add_child(underwater)
	torch = OmniLight3D.new()
	# Its range is set as the player takes a light in hand (Sky._update_torch).
	PixelView.set_light_range(torch, PixelView.light_range(5.0))
	torch.light_color = TORCH_COLOR
	torch.light_energy = 0.0
	# Shadows of everything around but the player holding it (see sky.gd for when).
	torch.shadow_caster_mask = TORCH_CASTERS
	torch.top_level = true
	add_child(torch)
	fishing_line = FishingLine.new()
	add_child(fishing_line)
	kite_view = KiteView.new()
	add_child(kite_view)
	gesture_icon = snore_letter()
	gesture_icon.visible = false
	add_child(gesture_icon)
	for i in SNORE_LETTERS:
		var z := snore_letter()
		z.visible = false
		snore.append(z)
		add_child(z)
	for i in TUNES:
		var n := snore_letter()
		n.visible = false
		tunes.append(n)
		_tune_from.append(-1.0)
		_tune_side.append(1.0)
		add_child(n)


static func sprite_material(shader: Shader, tex: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("sprite_texture", tex)
	return m


## Puts things in the hands, each {} or {"sprite", "colour", "anim"} (see Figure), and
## says which hand is in use ("left" or "right"); the sheet is drawn again on a change.
func hold(left: Dictionary, right: Dictionary, active: String) -> void:
	var next := {"left": left, "right": right, "active": active}
	if str(next) == str(held):
		return
	held = next
	if sprite != null:
		_redraw()


## Shows the figure in look `worn` (Figure.dressed); the sheet is drawn again on a change.
func dress(worn: Array) -> void:
	if worn == look:
		return
	look = worn
	if sprite != null:
		_redraw()


## Shows the colours of `l` (Looks, {} for the default's) and of the clothes of `gear`
## dyed `dyes` (Inventory.gear, gear_dye; Figure.dye_colours): the shader swaps them, the
## sheet stays (its layers come from Figure.dressed with the same looks).
func paint(l: Dictionary, gear := {}, dyes := {}) -> void:
	if l == looks and gear == _gear and dyes == _dyes:
		return
	looks = l
	_gear = gear.duplicate()
	_dyes = dyes.duplicate()
	if sprite != null:
		Figure.paint(sprite.material_override, looks, _gear, _dyes)
		Figure.paint(underwater.material_override, looks, _gear, _dyes)


## Builds the sheet of the look and what is held over the next frames (see
## place_sprite), or takes it from the ones built before.
## The deaths' columns are built only while the body lies dead (_falls_wanted): building
## them with every sheet cost the frames after each change of what is held (frame_test).
func _redraw() -> void:
	var falls := _falls_wanted()
	var dances: bool = Gestures.of(gesture).get("dance", false) or hang_at.is_finite()
	var key := str(look) + str(held) + ("|falls" if falls else "") + ("|dances" if dances else "")
	_build = null
	if _sheets.has(key):
		_use(_sheets[key])
		return
	_build = Figure.new(look, held)
	_build.falls = falls
	_build.dances = dances
	_build_key = key


## Whether the sheet needs the deaths' columns: the player's own body, dead.
func _falls_wanted() -> bool:
	return may_die and dead


func _use(s: SpriteSheet) -> void:
	var thrown := sheet != whole
	whole = s
	if not thrown:
		_show_sheet(s)


func _show_sheet(s: SpriteSheet) -> void:
	sheet = s
	for layer in [sprite, xray, underwater]:
		layer.material_override.set_shader_parameter("sprite_texture", sheet.texture)


## Swings the hand in use once over `seconds`, turned towards world point `at` (none
## when INF): `kind` is one of player.yaml `works`, or "" for the one of the
## tool in that hand. A swing that comes while one is past its strike starts anew, so
## work held down keeps swinging.
func work(kind: String, seconds: float, at := Vector3.INF, start := 0.0) -> void:
	kind = work_kind_for(kind)
	if work_kind != "" and _work_time < work_length * 0.5:
		return
	# Working ends a gesture.
	gesture = ""
	work_kind = kind
	swing = _swing_for(kind)
	_raised = ""
	work_length = maxf(seconds, MIN_WORK)
	# A drawn shot let go plays from the moment it is loosed (`start` of the work), not from raising the bow.
	_work_time = work_length * clampf(start, 0.0, 0.99)
	work_n += 1
	work_at = at
	if at != Vector3.INF:
		var to := Vector2(at.x - position.x, at.z - position.z)
		if to.length() > 0.1 * CELL:
			facing = SpriteSheet.direction_of(to)


## The work under way takes `seconds` in all, as far along as it is: the server's answer to one begun before it
## (HandsAhead) may name another pace than the one foreseen.
func retime(seconds: float) -> void:
	if work_kind != "" and not is_equal_approx(seconds, work_length):
		var share := _work_time / work_length
		work_length = maxf(seconds, MIN_WORK)
		_work_time = share * work_length


## The animation work `kind` is played by: the one the blade is raised for, or any of player.yaml `swings`.
func _swing_for(kind: String) -> String:
	var all: Array = Figure.data().get("swings", {}).get(kind, [kind])
	return _raised if _raised in all else str(all[randi() % all.size()])


## A blow from `from` (world units), of `power` 0..1 past a plain one, meets the body: its picture flinches and flashes
## red as a beast's does (Flinch; the user's pick 2027-01-02).
func take_blow(from: Vector3, power := 0.0) -> void:
	var way := PixelView.screen_dir(Vector2(position.x - from.x, position.z - from.z))
	_blow_side = 1.0 if way.x >= 0.0 else -1.0
	_blow_power = clampf(power, 0.0, 1.0)
	_blow_time = 0.0


## The blow that ends them: all of the figure is white for `seconds`.
func whiten(seconds: float) -> void:
	_white_till = Flinch.clock() + seconds


## The work under way stands still for `seconds`: a blow meets a body (FightFx).
func hold_work(seconds: float) -> void:
	if work_kind != "":
		_work_hold = seconds


## The work `kind` plays (see work): itself, or for "" the one of the tool in the hand in
## use; "reach" when it has none or the figure knows no such work (another player's newer game).
func work_kind_for(kind: String) -> String:
	if kind == "":
		var thing: Dictionary = held.get(held.active, {})
		kind = thing.get("anim", "")
	return kind if Figure.data().works.has(kind) else "reach"


## Throws `thing` (the look of a thing out of the bag, Hands.look) to world point `at` with the hand in use, over
## `seconds`, whatever that hand holds put away meanwhile: the body turns there and swings the arm (THROW), and
## `loosed` is called with the hand's place as the thing leaves it. False, and nothing is thrown, while the last
## throw is still in the hand.
func throw(thing: Dictionary, seconds: float, at: Vector3, loosed: Callable) -> bool:
	if work_kind == THROW and not _loosed.is_null():
		return false
	# Whatever else the hands were at gives way.
	work_kind = ""
	work(THROW, seconds, at)
	if work_kind != THROW:
		loosed.call(position + Vector3(0.0, HEIGHT * CELL, 0.0))
		return true
	_loosed = loosed
	var hands := held.duplicate()
	hands[held.active] = thing.merged({"anim": THROW, "until": LOOSE}, true)
	var columns: Array = Figure.data().works[THROW].columns
	_throw_build = Figure.new(look, hands)
	_throw_build.first = columns.min()
	_throw_build.only = columns.max() - columns.min() + 1
	return true


## The thrown thing leaves the hand as high as it was seen in it last, in the frame before the strike, and beside the
## body, so that it never flies across the face: on the side it is thrown to, LOOSE_AHEAD px off the body's middle (half
## the way there at most), or LOOSE_ASIDE px on the hand's own side when thrown straight up or down the screen.
func _loose() -> void:
	if _loosed.is_null():
		return
	var cb := _loosed
	_loosed = Callable()
	var size := sheet.frame_size
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var dir := drawn_facing()
	var hand := Figure.hand_in(look, held, dir, THROW, LOOSE - 1)
	var across: float = LOOSE_ASIDE * px * (1.0 if hand.x >= size.x / 2 else -1.0)
	if dir.contains("e") or dir.contains("w"):
		var way := Vector2(work_at.x - position.x, work_at.z - position.z).dot(PixelView.right)
		across = clampf(way * 0.5, -LOOSE_AHEAD * px, LOOSE_AHEAD * px)
	var up: float = (size.y - hand.y - 0.5) * px / PixelView.slope
	if cb.is_valid():
		cb.call(sprite.global_position + Vector3(PixelView.right.x * across, up, PixelView.right.y * across))


## The throw is over, or cut short by another work, sleep or death: a thing still in the hand leaves it now, and the
## sheet of what the hands hold shows again.
func _end_throw() -> void:
	_loose()
	_throw_build = null
	_throw_sheet = null
	if sheet != whole:
		_show_sheet(whole)


## Picks the direction and animation for this step: the body turns the way it is
## pushed and walks, jumps, swims or stands, unless a work is playing; the walk and the
## swim go as fast as the body really went, `speed` cells a second (see gait).
func animate(dir: Vector2, speed: float, delta: float) -> void:
	_blow_time += delta
	_going = dir.length() > 0.1
	_sinks = lerpf(_sinks, (_last_y - position.y) / maxf(delta, 0.001), 1.0 - exp(-delta / GAIT_EASE))
	_last_y = position.y
	_torch_dt += delta
	_tune_clock += delta
	if dir.length() > 0.1:
		speed = clampf(speed, GAIT_LEAST * Body.SPEED, GAIT_MOST * Body.SPEED)
	gait = lerpf(gait, speed, 1.0 - exp(-delta / GAIT_EASE))
	if dead and anim in DEATHS:
		anim_time = minf(anim_time + delta, lying_time(anim))
		return
	if dead and may_die and not body.swimming and riding == "" and sheet.animations.has(DEATHS[0]):
		work_kind = ""
		gesture = ""
		if not sheet.falls_made:
			# The falls are built first, a few frames, the body standing meanwhile.
			if _build == null or not _build.falls:
				_redraw()
			anim = "idle"
			return
		anim = death_force if death_force in DEATHS else DEATHS[randi() % DEATHS.size()]
		anim_time = 0.0 if _seen_alive else lying_time(anim)
		return
	if not dead:
		_seen_alive = true
	if asleep or dead:
		work_kind = ""
		if anim != "sleep":
			anim = "sleep"
			anim_time = 0.0
		anim_time += delta
		return
	if _leap_from.is_finite():
		# Leaping off a vessel: turned the way it leaps, rising then falling.
		var way := Vector2(position.x - _leap_from.x, position.z - _leap_from.z)
		if way.length() > 0.05 * CELL:
			facing = SpriteSheet.direction_of(way)
		anim = "jump"
		anim_time = 0.0 if _leap_time < LEAP_TIME * 0.5 else 1.0 / sheet.animations.jump.fps
		return
	if look_way != Vector2.ZERO or guarding and guard_way != Vector2.ZERO:
		facing = SpriteSheet.direction_of(look_way if look_way != Vector2.ZERO else guard_way)
	elif body.skate > 0.0 and body.glide.length() > body.SKATE_CARVE_FROM:
		# Skating fast: turned the way the glide carves (Body._carve), not snapped to the stick.
		facing = SpriteSheet.direction_of(body.glide)
	elif dir.length() > 0.1:
		facing = SpriteSheet.direction_of(dir)
	if hang_at.is_finite():
		work_kind = ""
		gesture = ""
		_dance("dance_hang", delta)
		if anim != "dance_hang":
			# Its frame is still being built: a hand reached up meanwhile.
			anim = "reach"
			anim_time = 0.5 / sheet.animations.reach.fps
		return
	if not seat.is_empty():
		work_kind = ""
		gesture = ""
		anim = "ride"
		anim_time = 1.5 / sheet.animations.ride.fps if seat[3] else 0.0
		return
	if work_kind != "" and _throw_build == null:
		# A work plays once over its length, then the body walks or stands again.
		var held_still := minf(_work_hold, delta)
		_work_hold -= held_still
		_work_time += delta - held_still
		# A throw's last frame stays while the figure stands and what is left in its hands is being drawn: the thing
		# thrown may have been in them.
		var stays: bool = work_kind == THROW and _build != null and dir.length() <= 0.1
		if _work_time < work_length or stays:
			var frames: Array = sheet.animations[swing].frames
			anim = swing
			anim_time = minf(_work_time / work_length, 0.999) * frames.size() / sheet.animations[swing].fps
			if work_kind == THROW and _work_time >= work_length * LOOSE / frames.size():
				_loose()
			return
		work_kind = ""
	if gesture != "":
		# A sneeze (Gestures.SNEEZE) goes on while walking, the walk drawn, and ends by its time.
		var g := Gestures.of(gesture)
		var walks := dir.length() > 0.1
		var moves: bool = g.get("moves", false)
		if moves and Time.get_ticks_msec() / 1000.0 - _gesture_from >= float(g.time):
			gesture = ""
		elif walks and not moves or body.swimming or riding != "":
			gesture = ""
		elif not walks:
			if not g.is_empty() and sheet.animations.has(g.anim):
				if g.get("dance", false):
					_dance(g.anim, delta)
					return
				if anim != g.anim:
					anim = g.anim
					anim_time = 0.0
				anim_time += delta
				return
	if draw_pose >= 0.0 and not body.swimming and riding == "":
		# The weapon drawn: turned to its aim, a bow in the frame before it is loosed (the one before while barely
		# drawn), a blade held on to strike harder (WeaponAim.begin_blow) raised for the blow to come.
		var pose := work_kind_for("")
		if draw_at.is_finite():
			var to := Vector2(draw_at.x - position.x, draw_at.z - position.z)
			if to.length() > 0.1 * CELL:
				facing = SpriteSheet.direction_of(to)
		if pose != "aim":
			_raised = _swing_for(pose)
			pose = _raised
		var f := 2 if pose == "aim" and draw_pose >= DRAWN_FROM else 1
		anim = pose
		anim_time = (f + 0.5) / sheet.animations[pose].fps
		return
	if line_at.is_finite() and dir.length() <= 0.1 and not body.swimming and sheet.animations.has("rod"):
		# The rod held out over the water, towards the float.
		var to := Vector2(line_at.x - position.x, line_at.z - position.z)
		if to.length() > 0.1 * CELL:
			facing = SpriteSheet.direction_of(to)
		anim = "rod"
		anim_time = 0.0
		return
	var next := "idle"
	if riding != "" and sheet.animations.has("row"):
		# Afloat the body sits in its vessel; its rower rows while it goes, in time with
		# the oars (Boats.stroke of row_phase) or paddles with its one oar, the one carried sits still.
		anim = "sit"
		anim_time = 0.0
		if rowing and dir.length() > 0.1:
			# One oar (a raft's) is dipped on each side by turns, a stroke a side.
			anim = "paddle" if Boats.oars_of(riding) == 1 and sheet.animations.has("paddle") else "row"
			var t := Boats.paddle_stroke(row_phase) if anim == "paddle" else Boats.stroke(row_phase)
			anim_time = t * sheet.animations[anim].frames.size() / sheet.animations[anim].fps
		return
	if body.swimming:
		next = "swim"
	elif not body.on_ground:
		next = "jump"
	elif dir.length() > 0.1:
		next = "guard_walk" if guarding else "walk"
	elif guarding:
		next = "guard"
	if next != anim:
		if anim == "idle" or anim == "jump":
			# Setting off: the legs start at once at the pace the body goes.
			gait = speed
		anim = next
		anim_time = 0.0
	if anim == "jump":
		# Going up, then coming down.
		anim_time = 0.0 if body.velocity_y > 0.0 else 1.0 / Figure.data().animations.jump.fps
	elif anim == "idle":
		anim_time += delta
	else:
		anim_time += delta * gait / Body.SPEED


## Hangs on a zip line (ZipRide) for a frame: the feet at `at`, the hands on the rope at `hands`, facing `way`.
func hang(at: Vector3, hands: Vector3, way: String, delta: float) -> void:
	position = at
	hang_at = hands
	body.velocity_y = 0.0
	body.shove = Vector2.ZERO
	body.glide = Vector2.ZERO
	body.swimming = false
	body.climbing = false
	body.on_ground = true
	facing = way
	animate(Vector2.ZERO, 0.0, delta)


## Where the feet of a figure hanging on a rope are drawn: as far under its hands on the picture as they are in the frame, at
## any tilt of the view, never under the ground.
func _hung() -> Vector3:
	var far := PixelView.height_drawn(HANG_PIXELS / PixelView.PIXELS_PER_UNIT)
	return ZipLine.feet(body.world, hang_at, far / CELL) if body.world != null else hang_at - Vector3(0.0, far, 0.0)


## Dances `name`: a frame a half beat of the music heard (dance_beat), at the dance's own pace with none. Its columns are
## built first (Figure.dances), a few frames, the body standing meanwhile.
func _dance(name: String, delta: float) -> void:
	if not sheet.dances_made:
		if _build == null or not _build.dances:
			_redraw()
		anim = "idle"
		anim_time = 0.0
		return
	if anim != name:
		anim = name
		anim_time = 0.0
	if dance_beat >= 0.0:
		anim_time = (dance_beat * 2.0 + 0.001) / sheet.animations[name].fps
	else:
		anim_time += delta


## The time into death animation `name` at which its last frame shows, held from then on.
func lying_time(name: String) -> float:
	var a: Dictionary = sheet.animations[name]
	return (a.frames.size() - 0.5) / a.fps


## Where the sprite is drawn once the body lies at the end of its death animation (DeathFx).
func lying_position() -> Vector3:
	if not anim in DEATHS:
		return sprite.global_position
	return PixelView.snap(position - Vector3(PixelView.up.x, 0.0, PixelView.up.y) * LYING_FORWARD * CELL)


## How far the body has gone over in its death animation, 0 standing to 1 lying.
func _fallen() -> float:
	if not anim in DEATHS:
		return 1.0 if anim == "sleep" else 0.0
	var a: Dictionary = sheet.animations[anim]
	var last := float(a.frames.size() - 1)
	var k := clampf(anim_time * a.fps / last, 0.0, 1.0) if last > 0.0 else 1.0
	# The sitter goes down slowly, the others drop.
	return k * k


## Moves the body for `delta` seconds (see Body.step), jumping when `jump` is held, and
## picks its animation for the pace it went at.
## Draws the figure leaping to where the body is from `at` (world units): off a vessel
## by the jump button (Character.jump_off).
func leap_from(at: Vector3) -> void:
	_leap_from = at
	_leap_time = 0.0


## Is carried on the back of `mount`: where it is, turned as it is, its own legs still.
func ride(delta: float) -> void:
	_tune_clock += delta
	position = mount.position
	facing = mount.facing
	body.velocity_y = 0.0
	body.shove = Vector2.ZERO
	body.glide = Vector2.ZERO
	body.swimming = false
	body.on_ground = true
	work_kind = ""
	anim = "idle"
	anim_time = 0.0


## How many pixels the steps of the one who carries it let it down now.
func _ride_bob() -> int:
	if mount.anim != "walk" or mount.sheet == null:
		return 0
	return RIDE_BOB[int(mount.anim_time * mount.sheet.animations.walk.fps) % RIDE_BOB.size()]


func step(delta: float, jump: bool) -> void:
	if _leap_from.is_finite():
		_leap_time += delta
		if _leap_time >= LEAP_TIME:
			_leap_from = Vector3.INF
	hang_at = Vector3.INF
	var from := position
	if _resting(jump):
		# Standing still where the last whole step left it: that step again, at most REST_MS apart.
		body.jumped = false
	else:
		position = body.step(position, delta, jump)
		var still := position == from and _settled(jump)
		_rest_at = position if still else Vector3.INF
		_rest_ms = Time.get_ticks_msec()
	var went := Vector2(position.x - from.x, position.z - from.z) / CELL
	animate(body.move_input.limit_length(1.0), went.length() / maxf(delta, 0.001), delta)


## A body standing still on the ground with nothing pushing it is stepped whole at most this often (ms): each step
## asks the ground, the trunks, the drifts and the plants round it again (~0.3 ms on a PC, several on a phone), and
## at rest they give the same place. Whatever else moves it (the stick, a jump, a shove, the water's flow, ice,
## a ladder, a vessel, being put elsewhere) steps it at once; the ground dug from under it is met within REST_MS.
const REST_MS := 200
## Where the last whole step left the body standing still (INF: it was not), and when it ran.
var _rest_at := Vector3.INF
var _rest_ms := 0


## Whether this frame's step may be left out (see REST_MS).
func _resting(jump: bool) -> bool:
	return position == _rest_at and Time.get_ticks_msec() - _rest_ms < REST_MS and _settled(jump)


## Whether nothing but the ground holds the body: no stick, no jump, nothing pushing or carrying it, on the ground.
func _settled(jump: bool) -> bool:
	return not jump and body.move_input == Vector2.ZERO and body.on_ground and body.velocity_y == 0.0 \
		and body.glide == Vector2.ZERO and body.flow == Vector2.ZERO and body.shove == Vector2.ZERO \
		and body.nudge == Vector2.ZERO and not body.climbing and body.vessel <= 0.0 and not body.afloat \
		and not body.swimming and is_nan(body.climb)


## Puts the sprite on the body, snapped to whole pixels, and the torch in its hand (lights
## live where the shaders draw, so its position is sheared); first a step of building
## a new sheet if one is being built.
## The culling margin of the body's pictures for a body `y` world units high: the
## shaders draw it PixelView.slope times y north of where it stands, so a fixed margin
## lost it high up in a low view (tilt -4 is slope 2: gone from level ~24 up). Grown by
## whole CULL_STEPs, so it is set seldom.
func _fit_cull(y: float) -> void:
	var margin := CULL_MARGIN + ceilf(absf(y) * maxf(PixelView.slope, 1.0) / CULL_STEP) * CULL_STEP
	if margin == sprite.extra_cull_margin:
		return
	for node: MeshInstance3D in [sprite, xray, underwater]:
		if node != null:
			node.extra_cull_margin = margin


## Builds a step of the sheet under way (_redraw), once a frame: Main's frame calls it apart, before the camera
## places the figure, so that the frames after a change of what is held show it as a part of its own («figure»)
## and not the camera's; place_sprite does it where nothing has this frame (the others' figures, tools).
func build_step() -> void:
	_built_frame = Engine.get_process_frames()
	if _throw_build != null:
		# The throw's few frames first: the swing waits for them.
		for i in THROW_STEPS:
			if _throw_build.step():
				_throw_sheet = _throw_build.target
				_throw_build = null
				break
		return
	if _build == null:
		return
	var since := Time.get_ticks_usec()
	var done: bool = _build.step()
	# The dead stand until their falls are built: as many steps as a frame has room for, or they stood for 100 frames.
	while not done and _build.falls and Time.get_ticks_usec() - since < FALLS_US:
		done = _build.step()
	if done:
		if perf != null:
			perf.mark("figure")
		if _sheets.size() >= SHEETS_KEPT:
			_sheets.erase(_sheets.keys()[0])
		_sheets[_build_key] = _build.target
		_use(_build.target)
		_build = null


## Whether a sheet is being built (for a new look or what is held: the figure shows the old one meanwhile).
func dressing() -> bool:
	return _build != null


func place_sprite() -> void:
	if _built_frame != Engine.get_process_frames():
		build_step()
	var shown: SpriteSheet = _throw_sheet if _throw_sheet != null and anim == THROW else whole
	if shown != sheet:
		_show_sheet(shown)
	var drawn_at := position
	if hang_at.is_finite():
		drawn_at = _hung()
	elif mount != null and mount.hang_at.is_finite():
		drawn_at = mount._hung()
	if anim == "sleep":
		var way := drawn_facing()
		var forward := LYING_ALONG_FORWARD if way == "n" or way == "s" else LYING_FORWARD
		drawn_at -= Vector3(PixelView.up.x, 0.0, PixelView.up.y) * forward * CELL
	elif anim in DEATHS:
		# Lying across the screen as a sleeper does, nearer the viewer as it goes over.
		drawn_at -= Vector3(PixelView.up.x, 0.0, PixelView.up.y) * LYING_FORWARD * _fallen() * CELL
	elif anim == "sit" or anim == "paddle":
		drawn_at.y += sit_high * CELL
		if riding != "" and Boats.oars_of(riding) != 1:
			# On a boat's bench, as high as its rower: the frame is of one sitting on the ground.
			drawn_at += PixelView.up_drawn(BENCH_UP / PixelView.PIXELS_PER_UNIT)
	var way_drawn := drawn_facing() if mount != null else ""
	if mount != null:
		drawn_at += PixelView.up_drawn((RIDE_UP - _ride_bob()) / PixelView.PIXELS_PER_UNIT) \
			+ Vector3(PixelView.right.x, 0.0, PixelView.right.y) * float(RIDE_BACK[way_drawn]) / PixelView.PIXELS_PER_UNIT
	if not seat.is_empty():
		drawn_at += PixelView.up_drawn(seat[1] / PixelView.PIXELS_PER_UNIT) \
			+ Vector3(PixelView.right.x, 0.0, PixelView.right.y) * float(seat[2]) / PixelView.PIXELS_PER_UNIT
		if seat.size() > 4:
			drawn_at += seat[4]
	if leaping():
		drawn_at = feet()
	if anim in DEATHS:
		# A body longer than its frame has room for beside its feet lies further aside
		# (SpriteSheet.shifts).
		var f := sheet.frame_at(drawn_facing(), anim, anim_time)
		var px: int = sheet.shifts.get(Vector2i(f.x, f.y), 0) * (-1 if f.z == 1 else 1)
		if px != 0:
			drawn_at += Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px / PixelView.PIXELS_PER_UNIT
	if reel != Vector3.ZERO and anim != "sleep" and not anim in DEATHS:
		drawn_at += reel
	# (With the ground under it, where its outlines are drawn smooth.)
	sprite.global_position = PixelView.snap(drawn_at + GroundShift.way(position))
	if _blow_time < Flinch.lasts(_blow_power) and not anim in DEATHS:
		var px := Flinch.px(_blow_time, _blow_power)
		sprite.global_position += (Vector3(PixelView.right.x, 0.0, PixelView.right.y) * px.x * _blow_side + Vector3(0.0, px.y, 0.0)) / PixelView.PIXELS_PER_UNIT
	var red := PixelView.FLASH_WHITE if _white_till > 0.0 and Flinch.clock() < _white_till else Flinch.red(_blow_time)
	if red != PixelView.sprite_flash(sprite):
		PixelView.flash_sprite(sprite, red)
	_fit_cull(drawn_at.y)
	# On a stump's top (Body.on_trunk) the figure's depth only is brought a hair nearer: its feet stand as deep as the
	# cut under them.
	var lift := STUMP_LIFT if body.world != null and body.on_trunk(position) else 0.0
	if mount != null:
		lift = mount._lift + (RIDE_LIFT if way_drawn in ["n", "ne", "nw"] else -RIDE_LIFT)
	if not seat.is_empty():
		lift = SEAT_LIFT + seat_lift
	if lift != _lift or (anim == "sleep") != _lay:
		_lift = lift
		_lay = anim == "sleep"
		sprite.material_override.set_shader_parameter("depth_lift", lift)
		xray.material_override.set_shader_parameter("depth_lift", lift + CAT_NEAR if anim == "sleep" else lift)
	if body.swimming and fmod(Time.get_ticks_msec() / 1000.0, 1.2) < 0.6:
		# A swimmer bobs on the water by a pixel.
		sprite.global_position.y += 1.0 / PixelView.PIXELS_PER_UNIT
	var line: float = body.water_level * CELL if body.water_level > -INF and riding == "" else -1000.0
	var way := drawn_facing()
	var roll := 0.0
	if dived():
		# All of the figure is under the water, its picture too, however near the surface that reaches.
		line = position.y + SUNK
		if anim == "swim" and (_going or _sinks > SINKS):
			# A diver goes head first, lying in the water: the picture is turned by quarters (roll_card), so its
			# pixels stay whole.
			var turned := _prone(way if _going else "s")
			way = turned[0]
			roll = turned[1]
		mouth_off = [Vector2(0, -2), Vector2(4, 2), Vector2(0, 5), Vector2(-4, 2)][int(roll)]
	var frame := sheet.frame_uv(way, anim, anim_time)
	var hidden := sheltered and anim == "sleep"
	if sprite.visible == hidden:
		sprite.visible = not hidden
	if dissolve != _dissolve_set:
		_dissolve_set = dissolve
		sprite.material_override.set_shader_parameter("dissolve", dissolve)
	# In whole steps of the dither: each set packs the material again for the GPU.
	var fade := floorf(maxf(away_fade(), unseen) * 16.0) / 16.0
	if fade != _fade_set:
		_fade_set = fade
		sprite.material_override.set_shader_parameter("fade", fade)
	xray.visible = silhouette and not bears and drawn and dissolve <= 0.0 and sprite.visible
	for layer in [sprite, xray, underwater]:
		layer.global_position = sprite.global_position
		# Only what changed is set (PixelView.give): each set packs the material again for the GPU.
		PixelView.give(layer.material_override, &"water_line", line)
		PixelView.give(layer.material_override, &"frame_uv", frame)
	for layer in [sprite, underwater]:
		PixelView.give(layer.material_override, &"roll", roll)
	# Water shows the body under it tinted; a bog's is too murky to see through.
	PixelView.give(sprite.material_override, &"ripple", PixelView.paint3(MURKY_RIPPLE if body.murk > 0 else FOAM_RIPPLE))
	PixelView.give(sprite.material_override, &"splash", 1.0 if body.swimming else 0.0)
	var tint: Array = SWAMP_TINT if body.murk > 0 else CLEAR_TINT
	PixelView.give(underwater.material_override, &"shallow", PixelView.paint3(tint[0]))
	PixelView.give(underwater.material_override, &"deep", PixelView.paint3(tint[1]))
	PixelView.give(underwater.material_override, &"murky", SWAMP_SHARE if body.murk > 0 else CLEAR_SHARE)
	underwater.visible = drawn and line > -1000.0 and not body.in_bog and unseen < 0.5
	_find_flame()
	# The torch is held a little towards the viewer, as far to the side as the hand that
	# holds it (two lights, between them), not in the middle of the body, where its light
	# looked like the head's own; as high as torch_height.
	var side_to := 0.0
	if not flames_at.is_empty():
		var side := 0.0
		for f: Vector3 in flames_at:
			side += Vector2(f.x - sprite.global_position.x, f.z - sprite.global_position.z).dot(PixelView.right)
		side_to = clampf(side / flames_at.size(), -HAND_SIDE, HAND_SIDE)
	_hold_torch(side_to)
	torch.global_position = PixelView.shear(position + torch_offset())
	_snore(drawn_at)
	_show_tunes(drawn_at)
	_show_gesture(drawn_at)
	_show_away(drawn_at)
	if marks_off or unseen >= 0.5:
		gesture_icon.visible = false
		for z: Sprite3D in snore + tunes:
			z.visible = false
	_show_thought(drawn_at)
	_show_line()
	_show_kite()


## Shows why the player does not look at the game (see `away`; "" they look again), since
## `since` (ServerTime.now seconds).
func set_away(why: String, since: float = 0.0) -> void:
	away_since = since
	if why == away:
		return
	away = why
	if why != "" and _away_parts.is_empty():
		for i in 3:
			var z := snore_letter()
			z.visible = false
			_away_parts.append(z)
			add_child(z)
	var pictures := {"menu": away_cloud_texture(), "typing": away_dot_texture()}
	for i in _away_parts.size():
		var z := _away_parts[i]
		z.visible = pictures.has(why)
		if z.visible:
			z.texture = pictures[why]
			z.modulate.a = 1.0


## The parts of `away` over the body drawn at `at`: the clouds going round the head, the
## dots waving over the name (a gesture's icon gives way to them).
func _show_away(at: Vector3) -> void:
	if not away in ["menu", "typing"]:
		return
	var off := marks_off or unseen >= 0.5
	for z in _away_parts:
		z.visible = not off
	if off:
		return
	gesture_icon.visible = false
	var t := Time.get_ticks_msec() / 1000.0
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var over := at + PixelView.up_drawn(HEIGHT * CELL + gesture_icon_high)
	match away:
		"typing":
			for i in 3:
				var hop := 1.0 if fposmod(t / DOTS_WAVE - i / 6.0, 1.0) < 1.0 / 6.0 else 0.0
				_away_parts[i].position = PixelView.shear(over + PixelView.up_drawn(hop * px)
					+ Vector3(PixelView.right.x, 0.0, PixelView.right.y) * (i - 1) * 5.0 * px)
		"menu":
			var head := at + PixelView.up_drawn(HEIGHT * CELL - HEAD_DOWN * px)
			var right := Vector3(PixelView.right.x, 0.0, PixelView.right.y)
			var back := Vector3(PixelView.up.x, 0.0, PixelView.up.y)
			for i in 3:
				var a := t / CLOUDS_ROUND * TAU + i * TAU / 3.0
				var z := _away_parts[i]
				# The far half of the round goes behind the head: the figure's depth hides it.
				var behind := sin(a) < 0.0
				z.no_depth_test = not behind
				# Set back from the camera and as much down, it stays where it is drawn.
				var set_back := back * CLOUD_BEHIND - PixelView.up_drawn(CLOUD_BEHIND) if behind else Vector3.ZERO
				z.position = PixelView.shear(head + right * cos(a) * CLOUDS_WIDE * px
					- PixelView.up_drawn(sin(a) * CLOUDS_HIGH * px) + set_back)


## How much of the figure is left out, 0..1: none while the player looks, in a window or
## writes; for one left alone or gone from the game, more the longer (not straight: fast at
## first, then slower, never past FADE_MOST).
func away_fade() -> float:
	if away != "idle" and away != "hidden":
		return 0.0
	var gone := maxf(0.0, Time.get_ticks_usec() / 1000000.0 - away_since)
	return FADE_MOST * (1.0 - exp(-gone / FADE_TIME))


## The pictures of a small cloud and of a dot, made once.
static func away_cloud_texture() -> Texture2D:
	if _cloud_texture == null:
		_cloud_texture = _picture(["..kkk...", ".kccckk.", "kcccccck", "kssssssk", ".kkkkkk."])
	return _cloud_texture


static func away_dot_texture() -> Texture2D:
	if _dot_texture == null:
		_dot_texture = _picture([".kk.", "kwwk", "kwwk", ".kk."])
	return _dot_texture


static var _cloud_texture: Texture2D
static var _dot_texture: Texture2D


## The pictures of a thought in the order they show, made once: THOUGHT_COMES, then the cloud with one, two and three dots.
static func thought_textures() -> Array[Texture2D]:
	if _thought_textures.is_empty():
		for i in THOUGHT_COMES.size() + 3:
			var rows := []
			for y in THOUGHT_SHAPE.size():
				var row: String = THOUGHT_SHAPE[y]
				if y < THOUGHT_COMES[mini(i, THOUGHT_COMES.size() - 1)]:
					row = ".".repeat(row.length())
				for dot in range(1, 4):
					row = row.replace(str(dot), "o" if dot <= i - THOUGHT_COMES.size() + 1 else "w")
				rows.append(row)
			_thought_textures.append(_picture(rows))
	return _thought_textures


## A small picture from rows of letters: k the dark edge, w the interface's ink, c a
## cloud's white, s its shade, p the shade of what is white as paper, o a dot on it.
static func _picture(rows: Array) -> Texture2D:
	var inks := {"k": UiStyle.DARK_INK, "w": UiStyle.INK, "c": Color("#e8eef2"), "s": Color("#b8c4cc"), "p": Color("#d9c79c"),
		"o": Color("#5a4632")}
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if inks.has(rows[y][x]):
				img.set_pixel(x, y, inks[rows[y][x]])
	return ImageTexture.create_from_image(img)


## Turns the figure to world point `at` (a call «Сюда» pointed at, Controls.call_at).
func face_point(at: Vector3) -> void:
	var to := Vector2(at.x - position.x, at.z - position.z)
	if to.length() > 0.1 * CELL:
		facing = SpriteSheet.direction_of(to)


## Starts gesture `name` (Gestures.LIST, "" stops it); the same one going goes on.
func set_gesture(name: String) -> void:
	if name == gesture:
		return
	gesture = name
	_gesture_from = Time.get_ticks_msec() / 1000.0
	anim_time = 0.0


## The icon of the gesture going over the head of the body drawn at `at`, its first
## Gestures.ICON_TIME seconds, fading out at the end.
func _show_gesture(at: Vector3) -> void:
	var t := Time.get_ticks_msec() / 1000.0 - _gesture_from
	gesture_icon.visible = gesture != "" and t < Gestures.ICON_TIME and Gestures.of(gesture).get("icon", true)
	if not gesture_icon.visible:
		return
	gesture_icon.texture = UiStyle.icon_alone("g_" + gesture)
	gesture_icon.modulate.a = clampf((Gestures.ICON_TIME - t) / 0.4, 0.0, 1.0)
	# Its lower edge where that of an icon of the interface's size is: a gesture's is larger and would cover the hair.
	var lift := (gesture_icon.texture.get_height() - UiStyle.ICON_SIDE) * 0.5 / PixelView.PIXELS_PER_UNIT
	gesture_icon.position = PixelView.shear(at + PixelView.up_drawn(HEIGHT * CELL + gesture_icon_high + lift))


## The figure thinks something over at this moment (`thought`), the day as light as `day` (Clock.daylight): asked again each
## frame it goes on.
func think(day := 1.0) -> void:
	_thought_glow = lerpf(THOUGHT_NIGHT, 1.0, day)
	if not thinking():
		_thought_from = _tune_clock
	# To the end of the round in which it would have faded by now.
	var dots_from := _thought_from + THOUGHT_COMES.size() * THOUGHT_COME
	var rounds := maxf(1.0, ceilf((_tune_clock + THOUGHT_FADE - dots_from) / (4.0 * THOUGHT_DOT)))
	_thought_till = dots_from + rounds * 4.0 * THOUGHT_DOT


## Whether a thought hangs over the head now.
func thinking() -> bool:
	return _tune_clock < _thought_till


## The thought over the head of the body drawn at `at`; a gesture's icon, the dots and the clouds of `away` go before it.
func _show_thought(at: Vector3) -> void:
	var on := thinking() and not marks_off and unseen < 0.5 and drawn and not dead and not asleep and not gesture_icon.visible \
		and not away in ["menu", "typing"]
	if thought == null:
		if not on:
			return
		thought = snore_letter()
		add_child(thought)
	thought.visible = on
	if not on:
		return
	var t := _tune_clock - _thought_from
	var picture := floori(t / THOUGHT_COME)
	if picture >= THOUGHT_COMES.size():
		# One dot, two, three, and the three once more.
		var dots := floori((t - THOUGHT_COMES.size() * THOUGHT_COME) / THOUGHT_DOT) % 4
		picture = THOUGHT_COMES.size() + mini(dots, 2)
	thought.texture = thought_textures()[picture]
	thought.modulate = Color(_thought_glow, _thought_glow, _thought_glow, clampf((_thought_till - _tune_clock) / THOUGHT_FADE, 0.0, 1.0))
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var high := maxf(PixelView.height_drawn(HAIR * px), name_top) + PixelView.height_drawn(THOUGHT_AT.y * px)
	thought.position = PixelView.shear(PixelView.snap(at) + Vector3(PixelView.right.x * THOUGHT_AT.x * px, high, PixelView.right.y * THOUGHT_AT.x * px))


## Brings the light towards the flame's side slowly (TORCH_STEADY): the hand swings with
## each step, and a light that swung with it shook every shadow round the walker
## (2026-12-04). It starts at the flame after a pause (a figure not drawn).
func _hold_torch(side: float) -> void:
	var dt := _torch_dt
	_torch_dt = 0.0
	if dt > 0.5:
		torch_side = side
		return
	torch_side = lerpf(torch_side, side, 1.0 - exp(-dt / TORCH_STEADY))


## Where the light round the player is from their feet (unsheared): ahead towards the
## viewer, to the side of the hand that holds it, at its height.
func torch_offset() -> Vector3:
	var ahead := Vector3(-PixelView.up.x, 0.0, -PixelView.up.y) * TORCH_AHEAD
	return ahead + Vector3(PixelView.right.x, 0.0, PixelView.right.y) * torch_side + Vector3(0.0, torch_height, 0.0)


## The fishing line from the tip of the rod held out to the float (see line_at).
func _show_line() -> void:
	_show_net()
	if not line_at.is_finite() or not net_look.is_empty():
		fishing_line.visible = false
		return
	fishing_line.show_line(_rod_tip(), line_at, line_bite, line_float)


## The cast net from the hand to where it was thrown (see net_look): the body pulls at each of its pulls.
func _show_net() -> void:
	if net_look.is_empty() or not line_at.is_finite():
		if cast_net != null:
			cast_net.rest()
		return
	if cast_net == null:
		cast_net = CastNet.new()
		add_child(cast_net)
	var had := cast_net.pulls
	cast_net.step(get_process_delta_time(), net_look, line_at, _reel_at())
	if cast_net.pulls > had:
		work("reach", NET_PULL, line_at)


## Whether the cast net in the hand in use is out of it.
func net_away() -> bool:
	return cast_net != null and cast_net.away()


## Feels the wind for the kite in the hand in use (kite_air, kite_to) on `clock` where the
## figure stands in `world`, how lit the sky is (`sky_light`, Sky.sky_light) and how much sun there is (`sun_light`,
## Sky.sun_light), and gives the kite the world for the ground and the walls round it.
func feel_wind(clock, world, sky_light: float, sun_light: float) -> void:
	var hand: Dictionary = held.get(held.active, {})
	if not kite_up and not kite_view.visible or hand.get("kite", {}).is_empty():
		return
	kite_air = KiteView.air_at(clock, world, position)
	kite_to = clock.wind_dir()
	KiteView.light = sky_light
	KiteView.sun = KiteView.shadow_sun(sun_light, clock.clouds)
	kite_view.find_ground(world)


## The kite in the hand in use, flown in the wind where the figure stands (see kite_air).
func _show_kite() -> void:
	var hand: Dictionary = held.get(held.active, {})
	var kite: Dictionary = hand.get("kite", {})
	if (kite.is_empty() or not kite_up) and not kite_view.visible:
		return
	if not kite.is_empty() and kite_dye != "":
		kite = kite.duplicate()
		kite.dye = kite_dye
	kite_view.fly(kite, _reel_at(), position, kite_air, kite_to, kite_up)


## Where the reel of the kite's cord is, in world units: its pixel in the frame shown (SpriteSheet.grips), else a
## guess at the middle of the body.
func _reel_at() -> Vector3:
	var f := sheet.frame_at(drawn_facing(), anim, anim_time)
	var grip: Variant = sheet.grips.get(Vector2i(f.x, f.y))
	if grip == null:
		return position + Vector3(0.0, KITE_HAND, 0.0)
	var size := sheet.frame_size
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var x: int = size.x - 1 - grip.x if f.z == 1 else grip.x
	var across: float = (x + 0.5 - floorf(size.x / 2.0)) * px
	var up: float = (size.y - grip.y - 0.5) * px / PixelView.slope
	return sprite.global_position + Vector3(PixelView.right.x * across, up, PixelView.right.y * across)


## Where the tip of the rod held out is, in world units: its pixel in the frame shown
## (SpriteSheet.tips), else a guess ahead of the body towards the float.
func _rod_tip() -> Vector3:
	var f := sheet.frame_at(drawn_facing(), anim, anim_time)
	var tip: Variant = sheet.tips.get(Vector2i(f.x, f.y))
	if tip == null:
		var to := Vector2(line_at.x - position.x, line_at.z - position.z)
		var ahead := to.normalized() * minf(ROD_AHEAD, to.length())
		return position + Vector3(ahead.x, ROD_HIGH, ahead.y)
	return _pixel_at(tip, f.z == 1)


## Where the head of the burning arrow on the bow drawn is (`shot_burns`), INF for none.
func shot_head() -> Vector3:
	if not shot_burns or draw_pose < 0.0:
		return Vector3.INF
	var f := sheet.frame_at(drawn_facing(), anim, anim_time)
	var tip: Variant = sheet.tips.get(Vector2i(f.x, f.y))
	if tip != null:
		return _pixel_at(tip, f.z == 1)
	# Seen from behind the bow is before the body, out of sight: the flame burns there all the same.
	var s := Vector2(draw_at.x - position.x, draw_at.z - position.z).normalized() if draw_at.is_finite() else Vector2.ZERO
	return position + Vector3(s.x * HEAD_AHEAD, HEAD_HIGH, s.y * HEAD_AHEAD)


## Where pixel `tip` of the frame shown (`flipped`) is, in world units.
func _pixel_at(tip: Vector2i, flipped: bool) -> Vector3:
	var size := sheet.frame_size
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var x: int = size.x - 1 - tip.x if flipped else tip.x
	var across: float = (x + 0.5 - floorf(size.x / 2.0)) * px
	var up: float = (size.y - tip.y - 0.5) * px / PixelView.slope
	# A little towards the viewer, so the line starts in front of the figure.
	return sprite.global_position + Vector3(PixelView.right.x * across, up, PixelView.right.y * across) \
		- Vector3(PixelView.up.x, 0.0, PixelView.up.y) * 0.05


## Puts flames_at on the frame shown: the frame's spot is a pixel of the upright quad
## (see PixelView.sprite_mesh), turned to face the view and made as tall as the
## shaders draw it (face_view, stand_tall).
func _find_flame() -> void:
	var f := sheet.frame_at(drawn_facing(), anim, anim_time)
	var spots: Variant = sheet.spots.get(Vector2i(f.x, f.y))
	if spots == null:
		if sheet.spots.is_empty():
			flames_at = []
			flames_behind = []
		return
	var size := sheet.frame_size
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	flames_at = []
	flames_behind = []
	for spot: Vector3i in spots:
		var x: int = size.x - 1 - spot.x if f.z == 1 else spot.x
		var across: float = (x + 0.5 - floorf(size.x / 2.0)) * px
		var up: float = (size.y - spot.y - 0.5) * px / PixelView.slope
		flames_at.append(sprite.global_position + Vector3(PixelView.right.x * across, up, PixelView.right.y * across))
		flames_behind.append(spot.z == 1)


## Whether the body is under the water, its head too (Body.under; another player's by the height of its water).
func dived() -> bool:
	return body.swimming and riding == "" and body.water_level * CELL - position.y > Body.UNDER * CELL


## Where a diver's mouth is drawn, in pixels of the picture from the middle of the body (y down): the bubbles go up from it.
var mouth_off := Vector2(0.0, -2.0)


## The picture of a diver going `way` (on the screen): the direction whose frame is drawn and the quarters of a turn it is
## rolled by, clockwise. Aside it lies face down, down the screen it goes head first, its back seen.
static func _prone(way: String) -> Array:
	match way:
		"e", "ne", "se":
			return ["e", 1.0]
		"w", "nw", "sw":
			return ["w", 3.0]
		"s":
			return ["n", 2.0]
	return ["n", 0.0]


## The way the body faces on the screen: `facing` is a way of the world, the camera
## may be turned.
func drawn_facing() -> String:
	return seat[0] if not seat.is_empty() else facing_on_screen()


func facing_on_screen() -> String:
	var way := facing
	var turns := int(sheet.animations.get(anim, {}).get("turns", 0)) if sheet != null else 0
	if turns != 0:
		# A dance round and round: an eighth more with each frame.
		way = SpriteSheet.COMPASS[posmod(SpriteSheet.COMPASS.find(facing) + turns * int(anim_time * sheet.animations[anim].fps), 8)]
	if anim == "sleep":
		if bed_head == Vector2i.ZERO:
			return "w"
		way = SpriteSheet.direction_of(Vector2(bed_head))
	if PixelView.up == Vector2(0.0, -1.0):
		return way
	var turn := SpriteSheet.COMPASS.find(way) / 8.0 * TAU
	return SpriteSheet.direction_of(PixelView.screen_dir(Vector2(-sin(turn), cos(turn))))


## The level of the cell the feet are in.
func level() -> int:
	return Body.level_at(position)


## The colour light `id` in hand shines in: its own (Items.light_tint: glowing mushrooms, burning sulphur), else a
## common flame's.
static func light_of(id: String) -> Color:
	var tint: Variant = Items.light_tint(id)
	return tint if tint is Color else TORCH_COLOR


## True if the body would overlap the cell.
func overlaps_cell(cell: Vector3i) -> bool:
	return Body.overlaps(position, cell)


## A letter "z" over a sleeper (see snore): an upright picture a texel a screen pixel,
## over everything, unlit.
static func snore_letter() -> Sprite3D:
	var z := Sprite3D.new()
	z.texture = snore_textures()[0]
	z.pixel_size = 1.0 / PixelView.PIXELS_PER_UNIT
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	z.no_depth_test = true
	z.shaded = false
	z.render_priority = 2
	z.top_level = true
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return z


## The pictures of SNORE_SHAPES, made once.
static func snore_textures() -> Array[Texture2D]:
	if _snore_textures.is_empty():
		for shape: Array in SNORE_SHAPES:
			var n: int = shape.size()
			var img := Image.create_empty(n + 2, n + 2, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			for y in n:
				for x in n:
					if shape[y][x] != "o":
						continue
					# A dark pixel under the bottom stroke only, so it reads over snow too.
					if y == n - 1:
						img.set_pixel(x + 1, y + 2, SNORE_EDGE)
			for y in n:
				for x in n:
					if shape[y][x] == "o":
						img.set_pixel(x + 1, y + 1, SNORE_INK)
			_snore_textures.append(ImageTexture.create_from_image(img))
	return _snore_textures


## The letters "z" over the body drawn at `at` while it sleeps: each in its turn rises
## from the head over SNORE_TIME, swaying aside, growing from a small "z" to a capital,
## fading in and out.
func _snore(at: Vector3) -> void:
	var on := anim == "sleep" and not dead
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y)
	var shapes := snore_textures()
	for i in snore.size():
		var z: Sprite3D = snore[i]
		# The first letter at once, the next ones after it.
		var t := anim_time / SNORE_TIME - float(i) / snore.size()
		z.visible = on and t >= 0.0
		if not z.visible:
			continue
		t = fposmod(t, 1.0)
		z.texture = shapes[mini(int(t * shapes.size()), shapes.size() - 1)]
		var aside := 0.4 + 2.0 * t + 0.2 * sin(t * TAU * 1.5)
		z.position = PixelView.shear(at + side * aside * CELL + PixelView.up_drawn((1.2 + 3.2 * t) * CELL))
		z.modulate.a = clampf(t / 0.15, 0.0, 1.0) * clampf((1.0 - t) / 0.3, 0.0, 1.0)


## A note rises over the figure (see tunes): a note of its instrument was heard. At most
## one each TUNE_GAP seconds; the sides it sways to take turns.
func tune_up() -> void:
	var now := _tune_clock
	if now - _tune_last < TUNE_GAP or tunes.is_empty():
		return
	_tune_last = now
	var i := _tune_next
	_tune_next = (_tune_next + 1) % tunes.size()
	_tune_from[i] = now
	_tune_side[i] = -_tune_side[(i + tunes.size() - 1) % tunes.size()]
	var shapes := tune_textures()
	# The inks in turn, the two shapes in turn: six looks before one comes again.
	_tune_count += 1
	tunes[i].texture = shapes[(_tune_count % TUNE_INKS.size()) * TUNE_SHAPES.size() + _tune_count % TUNE_SHAPES.size()]


## The pictures of TUNE_SHAPES in each of TUNE_INKS, made once.
static func tune_textures() -> Array[Texture2D]:
	if _tune_textures.is_empty():
		for ink: Color in TUNE_INKS:
			for shape: Array in TUNE_SHAPES:
				var h: int = shape.size()
				var w: int = shape[0].length()
				var img := Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8)
				img.fill(Color(0, 0, 0, 0))
				for y in h:
					for x in w:
						if shape[y][x] != "o":
							continue
						for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
							img.set_pixel(x + 1 + d.x, y + 1 + d.y, SNORE_EDGE)
				for y in h:
					for x in w:
						if shape[y][x] == "o":
							img.set_pixel(x + 1, y + 1, ink)
				_tune_textures.append(ImageTexture.create_from_image(img))
	return _tune_textures


## The notes over the body drawn at `at` (see tunes): a new one while it plays and none
## rose for TUNE_EVERY seconds; each one up and aside over TUNE_TIME, fading in and out.
func _show_tunes(at: Vector3) -> void:
	var now := _tune_clock
	if gesture.begins_with("play_") and not dead and not asleep and now - _tune_last >= TUNE_EVERY:
		tune_up()
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y)
	for i in tunes.size():
		var n: Sprite3D = tunes[i]
		var t := (now - _tune_from[i]) / TUNE_TIME if _tune_from[i] >= 0.0 else 1.0
		n.visible = t < 1.0 and drawn and not dead
		if not n.visible:
			continue
		var aside := _tune_side[i] * (0.5 + 1.2 * t) + 0.3 * sin(t * TAU * 1.3)
		n.position = PixelView.shear(at + side * aside * CELL + PixelView.up_drawn(HEIGHT * CELL + tune_high + (0.2 + 2.6 * t) * CELL))
		n.modulate.a = clampf(t / 0.12, 0.0, 1.0) * clampf((1.0 - t) / 0.35, 0.0, 1.0)


# --- The body, for the other modules (UI-4: they ask the player, not its body) ---------

## Whether the body swims.
func swimming() -> bool:
	return body.swimming


## Whether the body goes down to the bed or along it (Controls.dive).
func diving() -> bool:
	return body.dives


## Whether the body is on skates on ice.
func skating() -> bool:
	return body.skate > 0.0 and body.on_ice(position / CELL)


## How deep the water over the feet is (Body.water_depth).
func water_depth() -> float:
	return body.water_depth


## Whether the figure flies off a vessel (leap_from).
func leaping() -> bool:
	return _leap_from.is_finite()


## Where the figure's feet are (world units): the body's, or on their way in a leap off a vessel.
func feet() -> Vector3:
	if not leaping():
		return position
	var t := clampf(_leap_time / LEAP_TIME, 0.0, 1.0)
	return _leap_from.lerp(position, t) + Vector3(0.0, 4.0 * t * (1.0 - t) * LEAP_HIGH * CELL, 0.0)


## Whether the player steers the body (a stick or keys held).
func steering() -> bool:
	return body.move_input.length() > 0.1


## The way the body faces, radians (Body.heading).
func heading() -> float:
	return body.heading


## How fast the body glides on ice or water (Body.glide).
func glide_speed() -> float:
	return Vector2(body.glide).length()


## A blow knocks the body back (Body.knock).
func knock(dir: Vector2, speed: float, hop: float) -> void:
	body.knock(dir, speed, hop)


## A push moves the body by `by` cells (Body.nudge).
func nudge(by: Vector2) -> void:
	body.nudge += by


## The playtest's walking speed, jumps in the air and walk through everything (Body.noclip).
func set_moves(speed: float, air_jumps: bool, noclip := false) -> void:
	body.speed_scale = speed
	body.air_jumps = air_jumps
	body.noclip = noclip
