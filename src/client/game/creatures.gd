extends Node3D
## The animals drawn (the rules are Wildlife, src/shared, stepped by the world's
## session on the server; drawn is the client's copy, RemoteWildlife): a sprite for
## each, put where it walks and turned the way it goes, and the paw prints it leaves
## (see tracks.gd). Animals far from the player move in steps (Wildlife.FAR_STEP), and
## their sprites are put again only when the server moved them (Animal.fresh). A
## species' picture is its mod's sprites/creatures/<sprite>.png: a row a view (`views`:
## the side, facing right, mirrored for left; the front, as it comes at the camera; the
## back, as it goes away), each of `frames` frames: the
## first the animal at rest, then `walk` frames of its walk (or swim) played by the way
## it covers, two steps a round, or of a flyer's wing beat in the air; one that hops shows
## the second while in a leap (legs stretched) and the third as it takes off and lands;
## a flyer with `hop` frames (the last ones) hops with them as it goes about on the
## ground (one with none, a butterfly, sits still, slowly beating its wings), and `attack` frames after those its attack
## (as it leaps to bite, the first or its first `warns` while it warns one off, see Wildlife._fights);
## the frames left are idle ones (a tail flicked, the head bent down) shown now
## and then while it stands, or with `idle_anim` one idle animation played through
## now and then; after the attack `run` frames of its gallop, played by the way it
## covers while it flees, hunts or charges (RUNS), `hurt` ones of its flinch at a blow,
## and `death` ones. One with frames of death lies where it fell on the last of them
## till its carcass is taken: the carcass on the ground names the species (`body`,
## ActionsFight._wound), and this draws it (show_bodies, asked by Props), playing the
## death first when it fell in view, as the blow that killed it lands. Which
## view and which way is worked out here from how it moved on the screen: the server
## sends only where it is. A species with `tints` has its picture multiplied by one of
## them for each animal. A fish (Wildlife.dives) is drawn after the water, all of it in
## the water's colour, the more the deeper it swims (sprite_water.gdshader `whole`, its
## sprite's material_overlay); its own picture only casts its shadow on the bed. Under
## ice it shows faint, clearer under clear ice (IceView gives its materials the ice).
## An animal struck flinches as the blow meets it (flinch, struck_at): its picture jerks
## up and away from the one who struck and shakes back, in whole pixels.

const Content := preload("res://src/shared/content/content.gd")
const Pictures := preload("res://src/shared/content/pictures.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Flinch := preload("res://src/client/common/flinch.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const PlayerScript := preload("res://src/client/view/figures/player.gd")
## How far over or under the player one that hangs under the vault is drawn (world units).
const HALL_SEEN := 5.5
const SpriteShader := preload("res://shaders/sprite.gdshader")
const SoftShader := preload("res://shaders/sprite_soft.gdshader")
const FlockShades := preload("res://src/client/view/light/flock_shades.gd")
const UnderwaterShader := preload("res://shaders/sprite_water.gdshader")
const Wildlife := preload("res://src/shared/game/beasts/wildlife.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Incline := preload("res://src/client/game/incline.gd")
const Boats := preload("res://src/client/view/models/boats.gd")
const CELL := WorldData.CELL
## Past this scale along y a fish's picture is drawn behind the vessel over it (sprite_water.gdshader BY_HULL; no fish swims as
## deep, Wildlife.DEEPEST): one that comes this near a hull (its oars and half a fish), standing so far up the screen from where
## the fish swims (world units).
const BY_HULL := 4.0
const HULL_PAST := 1.3
const FISH_TALL := 1.0

## Wing beats a second; a bird of GLIDER_MASS kg or more glides on spread wings for the last GLIDES of each GLIDE_BEATS of them.
const FLAP_RATE := 3.0
const GLIDER_MASS := 0.4
const GLIDE_BEATS := 7.0
const GLIDES := 2.0
## The same of one that `soars`, circling over its land.
const SOARS := 6.0
## Frames a second of the wing beat of a flyer sitting still (see Wildlife.sits_still),
## seconds it sits with its wings still between two flutters, and how long a flutter lasts:
## each on its own clock, so they do not all flap at once.
const SIT_FLAP_RATE := 8.0
const SIT_GAP := Vector2(3.0, 9.0)
const SIT_FLUTTER := Vector2(0.5, 1.2)
## World units round a sprite's culling box for what the shaders move a little (the
## half pixel snap); the box is also widened by half the sprite's width, where the
## shadow pass turns the quad to face the light.
const CULL_MARGIN := 0.5
## A sprite's box is fitted again only when its height changes by more than this (world
## units): the shear moves a box by its height alone, so a walk on the level keeps it,
## and the box is grown by the shear of this much in the steepest slope (PixelView
## view_of: 2 at the lowest tilt). Every animal that moved used to be fitted each frame,
## the views of a whole turn round each time while the camera spun.
const FIT_SLACK := 0.5
const FIT_GROW := FIT_SLACK * 2.0
## How much more one way on the screen than the other a move must go to turn the animal
## from the side to the front or back and again (between the two it keeps its view).
const TURN_BIAS := 1.5
## How far a cart behind an animal comes round for each world unit it goes (radians).
const CART_TURNS := 2.5
## A move longer than this (world units) between two draws is a jump (a snapshot after
## a gap), not a walk: it turns the animal but plays no steps.
const JUMP := 3.0
## Seconds an animal stands still between idle frames, and how long one lasts; the last
## idle frame of a walker (its head down at the grass) lasts longer.
const IDLE_GAP := Vector2(2.0, 6.0)
const IDLE_HOLD := Vector2(0.4, 0.9)
const IDLE_LONG := Vector2(1.5, 3.5)
## How far into its leap out of the water (Animal.hop) a fish no longer turns round.
const LEAP_TURNED := 0.15
## Seconds after a leap it does not turn round in either.
const LEAP_SETTLES := 0.3
## Tail beats' frames a second of a fish holding itself against the current.
const HOLD_RATE := 7.0
## Rows of a picture: the side, the front, the back.
const SIDE := 0
const FRONT := 1
const BACK := 2
## World units a flyer goes on the ground a round of its hop (crouched, up, sitting).
const HOP_STEP := 0.36
## Seconds each frame of an idle animation shows (a species with `idle_anim`), and each of a warning of several (`warns`).
const IDLE_FRAME := 0.35
const WARN_FRAME := 0.25
## Seconds each frame of its head going down or up shows (`bow`), and of its lying down or getting up (`kneel`); how long it
## holds its head at the ground and how long each of those frames, and how long a breath of one asleep is.
const BOW_FRAME := 0.07
const KNEEL_FRAME := 0.14
const GRAZES := Vector2(2.0, 6.0)
const CHEWS := Vector2(0.22, 0.65)
const BREATH := 1.3
## The share of the idles with its head down; the rest are stirrings (its tail, its head up), frames of STIR seconds.
const GRAZES_OFTEN := 0.6
const STIR := 0.17
const STIRS := 5
## Seconds after it stopped till its first idle.
const FIRST_IDLE := Vector2(0.3, 1.6)
## Rounds of its walk a second in which it finishes the step it stopped in, and where in a round its feet are under it.
const SETTLES := 1.5
const FEET_UNDER := [0.3, 0.8]
## Turning about it shows its front or its back for so many seconds between its sides.
const PASSES := 0.13
## How much of its way (world units) the way it is drawn facing takes to follow the one it goes.
const WAY_EASE := 0.14
## How far one that goes in leaps (`bounds`) keeps to its place on the ground between them in a run (1 wholly, as in the walk).
const RUN_BOUNDS := 0.45
## The states in which one with `run` frames gallops: at its full speed, as it flees,
## hunts or charges (it goes about at a third of it, Wildlife._move).
const RUNS := ["flee", "hunt", "charge", "rush", "gallop"]
## What an animal wears is drawn so much nearer the camera than its body, its head over its rider so much (Player.SEAT_LIFT is
## between the two); and a ridden one stands once it has not moved for so many seconds.
const TACK_LIFT := 0.004
const HEAD_LIFT := 0.016
const RIDE_RESTS := 0.12
## How far a rider reaches to each side of the middle of the animal (world units).
const RIDER_HALF := 0.5
## The camera turned past this cosine lays every picture over the ground anew (some ten degrees).
const SPUN := 0.985
## The states in which it stands up to someone, its attack frames shown.
const FIGHTS := ["warn", "windup", "bite", "spent"]
## Two males at each other (`spar`): the seconds from one clash of their horns to the next, of a frame of it, and the share of a
## round at which the horns meet (Voices).
const SPAR_ROUND := 1.8
const SPAR_FRAME := 0.15
const SPAR_MEETS := 0.33
## Seconds of a frame of a dog sitting up, its tail going.
const WAG := 0.16
## A house cat sitting: the seconds of a frame, the frames of a round of it and the one its washing begins at; the seconds of a
## frame of one being stroked, and for how long it is.
const WASH_FRAME := 0.24
const WASH_ROUND := 40
const WASH_FROM := 22
const PET_FRAME := 0.3
const PETTED := 2.6
## Seconds a frame of rooting the ground is held.
const ROOT_FRAME := 0.15
## Seconds between two looks at where the one is whom a beast looks at.
const ALERT_LOOK := 0.3
## One that limps (RemoteWildlife.Animal.limps) with no frames of it (`limp`) goes so many pixels lower on every other step, on
## the bad leg.
const LIMP_PX := 1.0
## The part of its wind-up in which a beast's frames of it go by; the last is held for the rest.
const REARS_IN := 0.6
## Seconds each frame of its head at the water or the grass shows (a species with `graze`).
const DRINK_FRAME := 0.5
## The way a round of the run covers, in rounds of the walk's way (two steps): the
## boar's four frames of gallop a stride of 2.4 world units, 0.12 s each at its full speed.
const RUN_ROUND := 2.2
## Seconds the frames of a cry show altogether when its voice is not heard (cry), and after how many one that lies
## down is looked at again.
const CRY_TIME := 1.4
const SIT_AGAIN := 0.5
## How far (world units) one on its eggs is drawn toward the camera from the middle of the nest: its body over the
## straw before it, up to the rim.
const NEST_FORWARD := 3.0 / 16.0
## Seconds each frame of its flinch at a blow shows, and each frame of its death (the
## last stays).
const HURT_FRAME := 0.15
const DEATH_FRAME := 0.12
## A body (a carcass naming the species, see show_bodies) and the beast it was come in
## either order, the carcass with the chunk's things on the ground and the beast's going
## with the animals: each waits BODY_WAIT seconds for the other, taken for it within
## BODY_REACH world units.
const BODY_REACH := 1.5
const BODY_WAIT := 1.0
## Seconds a body that took its beast's sprite with no blow on it known waits before it
## falls: the reply naming the blow that killed it comes after the beast's going (its
## kill is done at once, Wildlife.hurt) and tells when the blade meets it (felled).
const BLOW_WAIT := 0.15
## An animal struck flinches as the weapon meets it, frames 3 and 4 of the swing (Flinch: its jerk, its shake, its red
## flash by sprite.gdshader, and the shove of a strong blow, less for one heavier than SHOVED_KG, SHOVED_LEAST at least).
## A blow at a point (another player's, struck_at) is taken by the animal drawn within FLINCH_SLACK of where blows
## land on it (BLOW_HEIGHT over its feet; the copy lags the server a little) whose striker
## stood within STRIKE_REACH of its body, with FLINCH_SLACK to spare.
const FLINCH_SLACK := 0.75
const SHOVED_KG := 90.0
const SHOVED_LEAST := 0.4
const BLOW_HEIGHT := 0.3
## A bird of the flocks in the air (Wings): how much later in their beat the wings of each next one are (shares of it), how many
## beats it makes from a glide to the next, and how far off its way (of an eighth of a turn) it keeps the view it has.
const WAVE := 0.11
const GLIDE_ROUND := 5.0
const OCTANT_KEEP := 0.62
## Higher than SHARP_UNDER over the ground (world units) it goes out of focus, BLUR_RISE pixels a unit, BLUR_MOST at most.
const SHARP_UNDER := 0.8
const BLUR_RISE := 1.3
const BLUR_MOST := 4.4
## How fast the height over the ground it is drawn for follows its own (world units a second): over a tree or a wall it jumps.
const OVER_EASE := 5.0
## Its feet touch the water every so many world units of its way while it brakes over it or runs on it to rise.
const FEET_STEP := 0.4
## How far behind its middle a fish's tail beats (tail), the share of its length.
const TAIL_AT := 0.45
const STRIKE_REACH := 1.4
## Blows waiting to land at once, at most.
const BLOWS_MOST := 16
## Tufts of fur and feathers (coat_colors): the share of a picture's darkest pixels left
## out, and where along the rest, darkest to lightest, its colours are picked (repeats
## make a colour commoner). They come off at BLOW_HEIGHT over its feet or the middle of a
## small one's body (COAT_MIDDLE of its height), whichever is lower.
const COAT_OUTLINE := 0.4
const COAT_PICKS := [0.15, 0.35, 0.5, 0.65, 0.8, 0.95]
const COAT_MIDDLE := 0.5


## How an animal is drawn now: its view, which way it goes, how far it has walked (for
## its steps) and its idle frame.
## The materials of the frames shown of late, of all the species together. Each frame of each breed from each side has one of its
## own, 40 thousand for the 112 species, and kept for good they went on growing in number as long as the game was played, 5 KB
## each (the nightly run, WA-090, 2027-01-01). They are kept by two lots: what is shown goes into the newer one, and when that is
## full the older is let go of. One that is still on a sprite lives on with it.
class Frames:
	## How many materials a lot holds: more than the beasts about a player go through in a minute or two.
	const LOT := 512
	var newer := {}
	var older := {}
	## The numbers given out to the species so far (Kind.first).
	var numbers := 0

	## The material kept by number `key`, null if there is none.
	func at(key: int) -> ShaderMaterial:
		var m: ShaderMaterial = newer.get(key)
		if m == null:
			m = older.get(key)
			if m != null:
				keep(key, m)
		return m

	func keep(key: int, m: ShaderMaterial) -> void:
		if newer.size() >= LOT:
			older = newer
			newer = {}
		newer[key] = m


## A species as drawn (Creatures.looks): its sprite's mesh and picture, how its frames
## fall, and the materials of its frames, each made as it is shown (Frames).
class Kind:
	var spec: Dictionary
	var tex: Texture2D
	var mesh: Mesh
	var tints: Array
	## The breed all of them look like now (its species' `winter_breed` in winter), -1: each its own.
	var worn := -1
	## The size of the body its first frame shows (world units, see body_size).
	var body := Vector2.ZERO
	## How far that body reaches to a side of its feet's middle in each view, and the picture (world units, see Incline).
	var reach := PackedFloat32Array()
	var wide := 1.0
	## Frames a row (a view each), of them its walk (or wing beat), views (1 or 3); the views' rows are there
	## once for each of its `breeds` (1 without any), and all those once for each look of its wool (`wool_looks`).
	var frames := 1
	var walk := 0
	var views := 1
	var breeds := 1
	var wools := 1
	## The frames after the walk: of a hop, an attack, a cry, sitting, a run, being hurt, death.
	var hop := 0
	var attack := 0
	## The first so many frames of the attack are its warning, gone through to and fro (a bull pawing the ground); the
	## leap to bite begins with the last of them.
	var warns := 1
	## Its limp, after the attack: how one that `limps` walks.
	var limp := 0
	## The first so many are its wind-up before a blow (Wildlife's `windup` state), gone through once in `windup` seconds; the
	## rest the blow.
	var rears := 1
	var windup := 0.5
	var cry := 0
	var sit := 0
	var run := 0
	var hurt := 0
	var death := 0
	## The first frame with its head down at the ground and how many, the idle ones before them of it going down; those of it
	## lying down, right before `sit`; whether the last but one of `sit` is a breath; the way a round of its walk covers (world
	## units); from when to when in a round one that goes in leaps is in the air (zero: it walks).
	var low := 0
	var lows := 0
	var bow := 0
	var kneel := 0
	var breathes := false
	var stride := 1.0
	var bounds := Vector2.ZERO
	## Whether its cry is drawn from the side alone: it turns so to cry (cry).
	var cry_aside := false
	## Whether its idle frames are one animation.
	var idle_anim := false
	## Seconds each of its idle frames shows (`idle_times`), and whether it lies down in rings to warn and to strike (`coils`).
	var idle_times: Array = []
	var coils := false
	## A fish's leap out of the water, the last of all: rising, at the top, falling.
	var leap := 0
	## The frames of one that is ridden (`ridden` of its species), the last of all: standing, its walk and its run with a rider,
	## from the front and from behind; in the side's row the head alone, laid over the rider from the front (astride).
	var ridden := 0
	## A dog's (WildlifeDog), the last of its row: sitting up with its tail going, then its walk with prey in its mouth; and all
	## the frames past the death but the leap: these and the ridden ones.
	var sits_up := 0
	var fetching := 0
	## Its last frames, rooting the ground (Rooting).
	var root := 0
	## A house cat's: how many of its `sits_up` frames, the last ones, are its washing, and its frames being stroked, the last of its row.
	var washes := 0
	var petted := 0
	var ends := 0
	## What it wears (`tack`), as a kind whose looks of the wool are the saddle, the bags and the harness on it; null for none.
	var tack: Kind = null
	## The materials of the head alone, by frame and tint.
	var heads := {}
	## How much nearer the camera all of it is drawn (sprite.gdshader depth_lift).
	var lift := 0.0
	## What comes off it struck (the species' `coat`: "none", "fur", "feathers") and the
	## colours of its own picture they take (coat_colors), a list for each breed.
	var coat := "none"
	var coat_colors: Array[PackedColorArray] = []
	## A fish: its own picture only casts the shadow on the bed, it is drawn over it after
	## the water (overs).
	var fish := false
	## How many tints or breeds it has, and the frames of one: views * frames for each look of its wool (see shown).
	var variants := 1
	var pictures := 1
	## Where its materials are kept, and the number of the first of them there (number_in).
	var kept: Frames
	var first := 0
	## A fish's materials over the water, for each tint or breed one a view and frame (empty for the others), made all at once
	## (IceView sets them all).
	var overs: Array = []
	## Its flight (its species' `aloft`), null for one drawn in the air by its own picture's frames.
	var wings: Wings = null

	## The number of frame `frame` of view `view` with its wool in look `wool` (AiRules.wool_look), as `material` takes it.
	func shown(wool: int, view: int, frame: int) -> int:
		return (wool * views + view) * frames + frame

	## Gives it its numbers in `frames_kept`, one a frame of each look.
	func number_in(frames_kept: Frames) -> void:
		kept = frames_kept
		variants = maxi(tints.size(), breeds)
		pictures = wools * views * frames
		first = kept.numbers
		kept.numbers += variants * pictures

	## The material of frame `shown` (see shown) in tint `tint` (any number), of breed `tint` for a species with breeds.
	func material(tint: int, shown: int) -> ShaderMaterial:
		var look := worn if worn >= 0 else tint % variants
		var key := first + look * pictures + shown
		var m := kept.at(key)
		if m == null:
			m = _make(look, shown)
			kept.keep(key, m)
		return m

	## The material frame `shown` is drawn with over the water, null but for a fish.
	func over(tint: int, shown: int) -> ShaderMaterial:
		return overs[tint % overs.size()][shown] if fish and not in_air(shown) else null

	## Whether frame `shown` is one of a fish's leap, out of the water.
	func in_air(shown: int) -> bool:
		return leap > 0 and shown % frames >= frames - leap

	func _make(t: int, shown: int) -> ShaderMaterial:
		var tint: Color = tints[t % tints.size()]
		var v := shown / frames
		var f := shown % frames
		var m := PlayerScript.sprite_material(SpriteShader, tex)
		if lift > 0.0:
			m.set_shader_parameter("depth_lift", lift)
		if spec.hangs:
			m.set_shader_parameter("over_cut", 1.0)
		if fish and not in_air(shown):
			# Its own picture only casts the shadow on the bed; the fish is drawn over it
			# after the water, which is drawn at priority 0 (as Player.underwater).
			m.set_shader_parameter("shadow_only", 1.0)
		m.set_shader_parameter("frame_uv", _uv(f, v, t))
		m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		if spec.flies and f >= 1 and f <= walk:
			# A wing beat in the air: its shadow is the front's frame laid flat, a bird
			# seen from above (sprite.gdshader flat_shadow), not its profile turned to the sun.
			var front := FRONT if views > FRONT else v
			m.set_shader_parameter("flat_shadow", 2.0 if v == SIDE and views > FRONT else 1.0)
			m.set_shader_parameter("shadow_uv", _uv(f, front, t))
		return m

	## The head alone of tint `tint` over a rider seen from the front, in frame `f` of the row (`ridden`).
	func head(tint: int, f: int) -> ShaderMaterial:
		var key := f * variants + tint % variants
		if not heads.has(key):
			heads[key] = _make(tint % variants, shown(0, SIDE, f))
			heads[key].set_shader_parameter("depth_lift", HEAD_LIFT)
		return heads[key]

	func _make_over(t: int, shown: int) -> ShaderMaterial:
		var tint: Color = tints[t]
		var w := PlayerScript.sprite_material(UnderwaterShader, tex)
		w.render_priority = 1
		w.set_shader_parameter("whole", 1.0)
		w.set_shader_parameter("frame_uv", _uv(shown % frames, shown / frames, t))
		w.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		return w

	## Where frame `f` of view `v` (past the views: those of the next look of its wool) in tint `t` (its breed, for a
	## species with breeds) lies in the picture.
	func _uv(f: int, v: int, t: int) -> Vector4:
		var rows := views * breeds * wools
		var row := ((v / views) * breeds + t % breeds) * views + v % views
		return Vector4(float(f) / frames, float(row) / rows, 1.0 / frames, 1.0 / rows)


## How a bird of the flocks is drawn in the air (its species' `aloft`): its picture has a row for each of five ways it goes
## on the screen (right, down right, down, up right, up; the other three are those mirrored), then as many of its shadow
## seen from above; in a row its wing beats, a glide and the beats of coming down with its feet out.
class Wings:
	const WAYS := 5
	var tex: Texture2D
	var mesh: Mesh
	var frames := 1
	var beats := 1
	var brakes := 0
	var rate := 14.0
	var glides := 0.0
	## Half the height of a frame, in world units: the bird is in its middle.
	var half := 0.0
	var mats: Array = []
	## The shadows of those high in the air.
	var shades: FlockShades

	## Frame `shown` in the picture: its place and size.
	func uv(shown: int) -> Vector4:
		var size := Vector2(1.0 / frames, 0.5 / WAYS)
		return Vector4((shown % frames) * size.x, (shown / frames) * size.y, size.x, size.y)

	## The picture of one bird out of focus (sprite_soft.gdshader): each has its own, as each is at a height of its own.
	func soft() -> ShaderMaterial:
		var m := PlayerScript.sprite_material(SoftShader, tex)
		m.set_shader_parameter("depth_lift", half)
		# Over the shadows and all that lies on the water.
		m.render_priority = 3
		return m

	func material(shown: int) -> ShaderMaterial:
		if mats[shown] == null:
			var row := shown / frames
			var m := PlayerScript.sprite_material(SpriteShader, tex)
			var size := Vector2(1.0 / frames, 0.5 / WAYS)
			var at := (shown % frames) * size.x
			m.set_shader_parameter("frame_uv", Vector4(at, row * size.y, size.x, size.y))
			m.set_shader_parameter("flat_shadow", 1.0)
			# The lower half of its picture is the near wing, no lower than the bird: low over water it does not go under.
			m.set_shader_parameter("depth_lift", half)
			m.set_shader_parameter("shadow_uv", Vector4(at, (row + WAYS) * size.y, size.x, size.y))
			mats[shown] = m
		return mats[shown]


class Look:
	var animal
	## At the bottom of a pit (_in_pit): its front alone is in sight over the rim.
	var in_pit := false
	## In the air by its picture of the flight (Wings), and which of the eight ways it goes there (0 right, a turn to the
	## screen's down each).
	var aloft := false
	var octant := 0
	## Where its feet touched the water last (world xz).
	var feet := Vector2.INF
	## How high over the ground it is drawn as (world units, under 0 not known yet), and its picture out of focus while it is
	## drawn by it (Wings.soft, `blurred`), blurred by so many pixels.
	var over := -1.0
	var soft: ShaderMaterial = null
	var blurred := false
	var blur := 0.0
	var sprite: MeshInstance3D
	var view := SIDE
	## 1 facing right on the screen, -1 left (the side view mirrored).
	var side := 0.0
	## The way it goes over the screen, eased; the view it passes through as it turns about, till when (0: none).
	var way := Vector2.ZERO
	var pass_view := SIDE
	var pass_till := 0.0
	## The way it goes over the ground (a unit long), for one that goes in leaps.
	var along := Vector2.ZERO
	## Its step is not done yet (_settle), and when it was last looked at.
	var stepping := false
	var step_at := 0.0
	## How far its head is on its way down (0 up, Kind.bow + 1 at the ground), till when it stays there; how far it lies
	## (0 up, Kind.kneel lying); how many frames of a stirring are left and which.
	var bowed := 0
	## Till when it is seen being stroked (pet).
	var petted_till := 0.0
	var bowed_till := 0.0
	var chews := 0
	var knelt := -1
	## When the next frame of either comes.
	var pose_at := 0.0
	var stirs := 0
	var stir := 0
	var last := Vector3.ZERO
	var walked := 0.0
	var idle := 0
	var change_at := 0.0
	## Till when a flyer sitting still flutters its wings (0 while they are still).
	var flutter_end := 0.0
	## The sprite's scale.x last put (0 before the first): set only when it changes.
	var flip := 0.0
	## Whether what is drawn of its attack is its wind-up, not the blow.
	var readies := false
	## When its bite began to be drawn (-1: it does not bite now).
	var bite_at := -1.0
	## A fish: how deep under the surface it was last drawn (world units, see _sink;
	## -1 for the others).
	var depth := -1.0
	## A fish whose picture comes under a vessel (_under_hulls).
	var under := false
	## A fish out of the water in a leap, and when (Time.get_ticks_msec) it may turn round after one.
	var leaping := false
	var turns_at := 0
	## Seconds since it flinched at a blow (while in Creatures._flinching), and which way
	## along the screen it jolted first (1 right, -1 left).
	var flinch := 0.0
	var flinch_side := 1.0
	## How strong that blow was past a plain one, 0..1 (Flinch.px).
	var flinch_power := 0.0
	## When its hurt frames began (-1: it is not hurt now, see _flinch_step), and its cry (-1: silent, see cry), which
	## lasts this many seconds.
	var hurt_at := -1.0
	var cry_at := -1.0
	## When it came up out of the earth to look round (the state "peek"), -1: it did not.
	var peek_at := -1.0
	var cry_time := CRY_TIME
	## Whether it is drawn on its eggs (_put).
	var on_eggs := false
	## What it wears and, ridden, its head over the rider (Kind.tack, Kind.head), null till first drawn; whether it is ridden:
	## drawn by `astride` alone.
	var tack: MeshInstance3D = null
	var head: MeshInstance3D = null
	var ridden := false
	## The way the cart behind it goes (world xz), which it faces itself; zero till first asked for (heading).
	var heading := Vector2.ZERO
	## How its picture lies over the ground (_lay_over): till when, in which view and camera, where it was then.
	var lies_till := 0.0
	var lies_view := -1
	var lies_right := Vector2.ZERO
	var lies_at := Vector3.INF
	## Seconds since it last went anywhere under its rider.
	var rests := 0.0
	## The body lying where it fell (show_bodies), waiting for it to go; null.
	var body: Body = null


## A beast killed lying where it fell till its carcass is taken (show_bodies).
class Body:
	var kind := ""
	var tint := 0
	## The look of its wool (AiRules.wool_look).
	var wool := 0
	## Where the carcass lies, and the way the beast went (world xz).
	var at := Vector3.ZERO
	var way := Vector2.RIGHT
	## Its sprite: none while it waits for the beast it was (`look`) to go, whose own it
	## takes then.
	var sprite: MeshInstance3D = null
	var look: Look = null
	var view := SIDE
	## 1 facing right on the screen, -1 left.
	var side := 1.0
	## When its death begins to be drawn: INF while it waits for the beast (till
	## `wait_until`), -INF for one that lay there before it came in view.
	var dies_at := -INF
	var wait_until := 0.0
	## Since when it is white, the blow that killed it landing (finish; INF: not).
	var white_from := INF
	## The id of the beast it was, once it took its sprite (-1 before; see felled).
	var beast := -1
	## Its frame of death drawn (-1: none yet).
	var frame := -1


## A fish broke the surface at `at`: out of the water into a leap, or back `down` into it.
signal splashed(at: Vector3, down: bool)
## A bird of a flock touched the water at `at` with its feet, coming down onto it or running over it to rise; `down`: with
## all of its body.
signal touched(at: Vector3, down: bool)

var wildlife
## The world (WorldData) the fish swim in: the water over them (see _sink).
var world
## The world's clock, for those with a look of their own in winter, and whether they wear it (_wear_season).
var clock = null
var _frosty := false
## Footprints (see tracks.gd); animals leave paw prints sized by their mass.
var tracks
## The performance statistics (PerfPanel), told how long the animals take a frame.
var perf
## The particle effects (Effects): tufts of fur or feathers off an animal struck.
var effects
## The rafts and boats drawn (Boats): the fish are drawn under them.
var boats
## The sky (Sky): the light the shadows of the birds high in the air fall by.
var sky
## The player (Player): a bat under the vault is seen from its own hall alone.
var player
## The kinds with a picture of their flight (Wings), and whether their shadows were begun this frame.
var _winged: Array[Wings] = []
var _shading := false
## kind -> its Kind: the picture, frames and materials of each species.
var looks := {}
var _sprites := {}
## Whether the animals watched glide between the server's snapshots (RemoteWildlife.glide).
var _glides := false
var _looks := {}
## The Looks of all the animals drawn, walked every frame (no lookups by animal).
var _shown: Array[Look] = []
## sprite -> the height its culling box was fitted at, and the views it was fitted for.
var _fitted := {}
var _views: Array = []
## The camera's right as the pictures were last laid over the ground for it (_lay_over).
var _lain_right := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
## [seconds left, Look, the striker's position] of blows not yet landed, and the Looks
## flinching now (walked every frame while there are any).
var _blows := []
var _flinching: Array[Look] = []
## Whether some fish was drawn under a vessel last (_under_hulls).
var _some_under := false
## Whether one killed flashes white first (FightFx: not with the effects off).
var whitens := true
## chunk -> {[species, where] -> Body}: the bodies lying in the chunks drawn (show_bodies).
var _bodies := {}
## The bodies dying or waiting for their beasts now (walked every frame while there are
## any), and the Looks of beasts with frames of death gone a moment ago, waiting for
## their bodies with their sprites as they were: [Look, till when].
var _dying: Array[Body] = []
## Those standing still as a blow lands (hold): Look -> [seconds left, where].
var _held_still := {}
var _fallen := []


## Draws the animals of `w` (RemoteWildlife) from now on, those there already and those to come.
func watch(w) -> void:
	_build_looks()
	wildlife = w
	_glides = w.has_method("glide")
	for a in w.animals:
		_on_born(a)
	w.born.connect(_on_born)
	w.gone.connect(_on_gone)
	w.stepped.connect(_on_stepped)
	if tracks != null:
		tracks.trails.watch(w)


## The species read anew (a hot reload, ModReload): their pictures, frames and tints
## again, and every animal drawn with them.
func relook() -> void:
	_build_looks()
	if wildlife == null:
		return
	for look in _shown.duplicate():
		var a = look.animal
		if not looks.has(a.kind):
			# Its species is gone from the data: the server takes it out too (Wildlife.reread).
			_on_gone(a)
			continue
		look.sprite.mesh = looks[a.kind].mesh
		look.view = SIDE
		a.frame = 0
		_show(a, look.sprite, 0)
		_fit(look.sprite)
	var now := Time.get_ticks_msec() * 0.001
	for key: Vector2i in _bodies:
		var lying: Dictionary = _bodies[key]
		for id: Array in lying.keys():
			var b: Body = lying[id]
			if not looks.has(b.kind):
				_lift(b)
				lying.erase(id)
			elif b.sprite != null:
				b.sprite.mesh = looks[b.kind].mesh
				b.frame = -1
				_draw_body(b, now)
				_fit_sprite(b.sprite, looks[b.kind].mesh)


func _build_looks() -> void:
	looks = {}
	var kept := Frames.new()
	_frosty = false
	for w in _winged:
		w.shades.queue_free()
	_winged.clear()
	for kind in AiRules.SPECIES:
		if kind == AiRules.HUMAN:
			continue
		var spec: Dictionary = AiRules.SPECIES[kind]
		var k := Kind.new()
		k.spec = spec
		k.tex = CreaturePictures.picture(spec)
		if k.tex == null:
			k.tex = CreaturePictures.missing(spec)
		k.frames = spec.frames
		k.views = spec.get("views", 1)
		k.breeds = maxi(1, spec.get("breeds", []).size())
		k.wools = spec.get("wool_looks", 1)
		k.tints = spec.tints if not spec.tints.is_empty() else [Color.WHITE]
		k.fish = Wildlife.dives(spec)
		var rows := CreaturePictures.rows_of(spec)
		k.mesh = PixelView.sprite_mesh(k.tex.get_width() / k.frames, k.tex.get_height() / rows, true)
		var img := image_of(k.tex)
		k.body = body_size(k.tex, k.frames, rows, img)
		k.wide = k.tex.get_width() / k.frames * 0.5 / PixelView.PIXELS_PER_UNIT
		k.reach = reaches(img, k.frames, rows, k.views)
		k.coat = spec.get("coat", "none")
		if k.coat != "none" and img != null:
			for breed in k.breeds:
				k.coat_colors.append(coat_colors(img, k.frames, rows, breed * k.views))
		k.leap = spec.get("leap", 0)
		k.walk = CreaturePictures.walk_frames(spec)
		k.ridden = spec.get("ridden", 0)
		k.sits_up = spec.get("sits_up", 0)
		k.fetching = spec.get("fetching", 0)
		k.root = spec.get("root", 0)
		k.washes = clampi(spec.get("washes", 0), 0, k.sits_up)
		k.petted = spec.get("petted", 0)
		k.ends = k.ridden + k.sits_up + k.fetching + k.root + k.petted
		k.tack = _tack_of(k, kept)
		var after := k.frames - 1 - k.walk - k.leap - k.ends
		k.hop = mini(spec.get("hop", 0), after)
		k.attack = mini(spec.get("attack", 0), after)
		k.warns = clampi(spec.get("warns", 1), 1, maxi(1, k.attack))
		k.limp = mini(spec.get("limp", 0), after)
		k.rears = clampi(spec.get("rears", 1), 1, maxi(1, k.attack - 1))
		k.windup = float(spec.get("windup", 0.5))
		k.cry = mini(spec.get("call", 0), after)
		var graze: Array = spec.get("graze", [])
		if graze.size() == 2 and int(graze[1]) > 0:
			k.low = graze[0]
			k.lows = graze[1]
			k.bow = clampi(spec.get("bow", 0), 0, maxi(0, k.low - 1 - k.walk))
		k.kneel = mini(spec.get("kneel", 0), after)
		k.breathes = spec.get("breathes", false) == true and int(spec.get("sit", 0)) > 1
		k.stride = float(spec.get("stride", 0.0))
		if k.stride <= 0.0:
			k.stride = 2.0 * (0.25 + 0.3 * clampf(0.5 + spec.mass / 80.0, 0.5, 1.0))
		var air: Array = spec.get("bounds", [])
		if air.size() == 2 and float(air[1]) > float(air[0]):
			k.bounds = Vector2(air[0], air[1])
		k.cry_aside = spec.get("call_aside", false) == true
		k.sit = mini(spec.get("sit", 0), after)
		k.run = mini(spec.get("run", 0), after)
		k.hurt = mini(spec.get("hurt", 0), after)
		k.death = mini(spec.get("death", 0), after)
		k.idle_anim = spec.get("idle_anim", false) == true
		k.idle_times = spec.get("idle_times", [])
		k.coils = spec.get("coils", false) == true and k.kneel > 0
		if String(spec.get("aloft", "")) != "":
			k.wings = _wings_of(spec)
			if k.wings != null:
				_winged.append(k.wings)
				add_child(k.wings.shades)
		k.number_in(kept)
		if k.fish:
			for t in k.variants:
				var over := []
				for shown in k.views * k.frames:
					over.append(k._make_over(t, shown))
				k.overs.append(over)
		looks[kind] = k


## What one of kind `k` wears, null for a species that wears nothing; its materials are `kept` with the rest.
static func _tack_of(k: Kind, kept: Frames) -> Kind:
	var tex := CreaturePictures.tack(k.spec)
	if tex == null:
		return null
	var t := Kind.new()
	t.spec = k.spec
	t.tex = tex
	t.frames = k.frames
	t.views = k.views
	# The saddle, the bags, the harness of a cart: as many of them as the picture has.
	t.wools = maxi(1, tex.get_height() * CreaturePictures.rows_of(k.spec) / k.tex.get_height() / k.views)
	t.tints = [Color.WHITE]
	t.lift = TACK_LIFT
	t.mesh = k.mesh
	t.number_in(kept)
	return t


static func _wings_of(spec: Dictionary) -> Wings:
	var w := Wings.new()
	w.tex = CreaturePictures.aloft(spec)
	if w.tex == null:
		return null
	w.beats = spec.beats
	w.brakes = spec.brakes
	w.frames = w.beats + 1 + w.brakes
	w.rate = spec.flap
	w.glides = spec.glides
	var high := w.tex.get_height() / (Wings.WAYS * 2)
	w.mesh = PixelView.sprite_mesh(w.tex.get_width() / w.frames, high)
	w.half = high * 0.5 / PixelView.PIXELS_PER_UNIT
	w.mats.resize(w.frames * Wings.WAYS)
	w.shades = FlockShades.new(w.tex, w.frames, Wings.WAYS * 2)
	return w


## Draws `a`, a bird of the flocks in the air, by its picture of the flight `w`: the way it goes on the screen, its wings
## beating a little after those of the bird ahead of it, still as it glides down, its feet out as it comes to the water.
func _show_aloft(a, look: Look, w: Wings, now: float, delta: float) -> void:
	if not look.aloft:
		look.aloft = true
		look.sprite.mesh = w.mesh
		look.sprite.material_overlay = null
		PixelView.incline_sprite(look.sprite, Vector3.ZERO)
		a.frame = -1
		_put(a, look)
		_fit(look.sprite)
	var frame := 0
	if a.state == "brake" or a.state == "patter":
		var on := Vector2(a.pos.x, a.pos.z)
		if on.distance_to(look.feet) >= FEET_STEP:
			look.feet = on
			touched.emit(a.pos, false)
	if a.state == "brake" and w.brakes > 0:
		frame = w.beats + 1 + posmod(int(now * w.rate * 0.8) + a.id, w.brakes)
	elif a.state == "glide":
		frame = w.beats
	else:
		var beat: float = now * w.rate + a.id * WAVE * w.beats
		frame = posmod(int(beat), w.beats)
		if w.glides > 0.0:
			# Some beats, then a glide, each bird in its own time.
			var round_: float = beat / w.beats / GLIDE_ROUND + a.id * 0.37
			if fposmod(round_, 1.0) < w.glides:
				frame = w.beats
	var turned := look.octant in [3, 4, 5]
	var row: int = [0, 1, 2, 1, 0, 3, 4, 3][look.octant]
	var shown := row * w.frames + frame
	_focus(a, look, w, delta)
	if shown != a.frame:
		a.frame = shown
		if look.blurred:
			look.soft.set_shader_parameter("frame_uv", w.uv(shown))
			look.sprite.material_override = look.soft
		else:
			look.sprite.material_override = w.material(shown)
	if look.blurred:
		if not _shading:
			_shading = true
			for all in _winged:
				all.shades.begin(sky, world)
		w.shades.add(a.pos, look.over, frame, row + Wings.WAYS, turned)
	var sx := -1.0 if turned else 1.0
	if sx != look.flip:
		look.flip = sx
		look.sprite.basis.x.x = sx


## Bird `a` high over the ground is drawn out of focus, the more the higher, and casts no sharp shadow (FlockShades).
func _focus(a, look: Look, w: Wings, delta: float) -> void:
	if sky == null:
		return
	var high: float = a.pos.y - FlockShades.ground_at(world, a.pos.x, a.pos.z)
	look.over = high if look.over < 0.0 else move_toward(look.over, high, OVER_EASE * delta)
	var blur := clampf((look.over - SHARP_UNDER) * BLUR_RISE, 0.0, BLUR_MOST)
	if (blur > 0.0) != look.blurred:
		look.blurred = blur > 0.0
		a.frame = -1
		look.sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if look.blurred else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if look.blurred and look.soft == null:
			look.soft = w.soft()
		look.blur = -1.0
	if look.blurred and absf(blur - look.blur) > 0.05:
		look.blur = blur
		look.soft.set_shader_parameter("blur", blur)


## `a` came down: drawn by its own picture again.
func _landed(a, look: Look) -> void:
	look.lies_till = 0.0
	look.aloft = false
	look.over = -1.0
	if look.blurred:
		look.blurred = false
		look.sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	look.sprite.mesh = looks[a.kind].mesh
	a.frame = -1
	look.flip = 0.0
	look.idle = 0
	look.change_at = 0.0
	look.feet = Vector2.INF
	_put(a, look)
	_fit(look.sprite)
	touched.emit(a.pos, true)


func _process(delta: float) -> void:
	if wildlife == null:
		return
	var t := Time.get_ticks_usec()
	if _glides:
		# The server's animals move between their snapshots (RemoteWildlife).
		wildlife.glide(delta)
	_wear_season()
	var now := Time.get_ticks_msec() * 0.001
	var beat := now * FLAP_RATE
	var flip := 1.0 if PixelView.right.x >= 0.0 else -1.0
	if not is_same(_views, PixelView.box_views):
		# The camera turns: every box again, for the views it may show; the bodies turned.
		_views = PixelView.box_views
		_fitted.clear()
		for look in _shown:
			if look.on_eggs:
				_put(look.animal, look)
			_fit(look.sprite)
		_turn_bodies(now)
	var spun := PixelView.right.dot(_lain_right) < SPUN
	if spun:
		_lain_right = PixelView.right
	for look in _shown:
		if look.ridden:
			continue
		var a = look.animal
		if look.sprite.visible == (a.state == "den"):
			# In its home nothing is seen of it.
			look.sprite.visible = a.state != "den"
		if player != null and looks[a.kind].spec.hangs:
			# Seen over the cut, so only from the hall it is in, or in the open.
			look.sprite.visible = absf(a.pos.y - player.position.y) < HALL_SEEN
		if a.fresh:
			a.fresh = false
			var sprite := look.sprite
			# One gliding less than a pixel since its picture was last put (most fish, most frames) is where it was.
			if looks[a.kind].bounds != Vector2.ZERO:
				# Where its picture is goes by how far it is in its leap.
				_went(a, look, flip)
			if _put(a, look) or a.hop > 0.0 or look.leaping or not _fitted.has(sprite):
				if look.depth >= 0.0:
					_leap_look(a, look)
				if absf(_fitted.get(sprite, INF) - sprite.position.y) > FIT_SLACK:
					_fit(sprite)
				_went(a, look, flip)
		elif not a.near:
			# Off every screen (Wildlife.look_from): its picture waits for its next step.
			continue
		elif spun:
			pass
		elif not (a.flying or a.hop > 0.0) and now < look.change_at and (look.pass_till == 0.0 or now < look.pass_till):
			# Its walk goes by the way it covered, which changes only when it is fresh.
			continue
		var wings: Wings = looks[a.kind].wings
		if wings != null and a.flying:
			_show_aloft(a, look, wings, now, delta)
			continue
		if look.aloft:
			_landed(a, look)
		var frame := _frame(a, look, beat, now)
		var view := look.view
		if look.pass_till > 0.0:
			if now < look.pass_till and view == SIDE and a.hop <= 0.0 and not a.state in ["rest", "bite", "windup"]:
				view = look.pass_view
			else:
				look.pass_till = 0.0
		var shown: int = looks[a.kind].shown(a.wool, view, frame)
		if shown != a.frame:
			a.frame = shown
			_show(a, look.sprite, shown)
		var sx := look.side if view == SIDE else 1.0
		if sx != look.flip:
			look.flip = sx
			look.sprite.basis.x.x = sx
		_lay_over(a, look, view, now)
	for w in _winged:
		if _shading or w.shades.visible:
			w.shades.finish()
	_shading = false
	_under_hulls()
	if not _blows.is_empty() or not _flinching.is_empty():
		_flinch_step(delta)
	if not _dying.is_empty() or not _fallen.is_empty():
		_bodies_step(now)
	if perf != null:
		perf.note("animals", t)


## Lays the picture of animal `a`, shown in view `view`, over the ground it stands on (Incline): anew as it went on, turned, or
## some seconds passed.
func _lay_over(a, look: Look, view: int, now: float) -> void:
	if world == null or now < look.lies_till and view == look.lies_view and PixelView.right.dot(look.lies_right) >= SPUN \
			and a.pos.distance_squared_to(look.lies_at) < Incline.AGAIN_AFTER * Incline.AGAIN_AFTER:
		return
	look.lies_till = now + Incline.AGAIN_IN
	look.lies_view = view
	look.lies_right = PixelView.right
	look.lies_at = a.pos
	var k: Kind = looks[a.kind]
	var lift := Vector3.ZERO
	if not (a.flying or k.fish or look.in_pit or look.on_eggs):
		lift = Incline.lifts(world, a.pos, k.reach[view], k.wide)
	PixelView.incline_sprite(look.sprite, lift)


## Those with a look of their own for the winter (`winter_breed`) put it on as it comes, and off after it.
func _wear_season() -> void:
	var frosty: bool = clock != null and clock.season == clock.WINTER
	if frosty == _frosty:
		return
	_frosty = frosty
	for kind: String in looks:
		var k: Kind = looks[kind]
		if k.spec.winter_breed != "":
			k.worn = k.spec.breeds.find(k.spec.winter_breed) if frosty else -1
	for look in _shown:
		if looks[look.animal.kind].spec.winter_breed != "":
			_show(look.animal, look.sprite, look.animal.frame)


## Puts the picture of animal `a` where it is, on whole pixels; false when it is there already.
func _put(a, look: Look) -> bool:
	var at: Vector3 = a.pos + Vector3(0.0, a.lift, 0.0)
	if look.on_eggs:
		at -= Vector3(PixelView.up.x, 0.0, PixelView.up.y) * NEST_FORWARD
	if look.aloft:
		at.y -= looks[a.kind].wings.half
	if a.limps and a.moving and looks[a.kind].limp == 0 and _on_bad_leg(a, look):
		at -= Vector3(PixelView.up.x, 0.0, PixelView.up.y) * LIMP_PX / PixelView.PIXELS_PER_UNIT
	if look.stepping and looks[a.kind].bounds != Vector2.ZERO:
		var ahead := _leap_ahead(a, look, looks[a.kind])
		at += Vector3(look.along.x, 0.0, look.along.y) * ahead
	at = PixelView.snap(at + GroundShift.way(a.pos))
	if at == look.sprite.position:
		return false
	look.sprite.position = at
	return true


## How far ahead of its place (world units, under 0 behind) `look`, one of kind `k` that goes in leaps, is drawn: it stays where
## it landed till it leaps again, though the rules move it evenly.
static func _leap_ahead(a, look: Look, k: Kind) -> float:
	var runs: bool = k.run > 0 and a.state in RUNS
	var way: float = k.stride * (RUN_ROUND if runs else 1.0)
	var t := fposmod(look.walked / way, 1.0)
	return (smoothstep(k.bounds.x - 0.1, k.bounds.y + 0.1, t) if runs else clampf((t - k.bounds.x) / (k.bounds.y - k.bounds.x), 0.0, 1.0)) * way \
			* (RUN_BOUNDS if runs else 1.0) - t * way * (RUN_BOUNDS if runs else 1.0)


## Whether limping animal `a` is on its bad leg now: a step of two, the shorter one.
static func _on_bad_leg(a, look: Look) -> bool:
	var step := 0.25 + 0.3 * clampf(0.5 + AiRules.SPECIES[a.kind].mass / 80.0, 0.5, 1.0)
	return fposmod(look.walked / (step * 2.0), 1.0) > 0.6


## Turns animal `a` toward whom it looks at (`alert`): the player where they are near, else the way the server faces it.
func _look_up(a, look: Look, views: int) -> void:
	if a.tack >= Tack.CARTED:
		# It cannot turn round in the shafts.
		return
	var to := Vector2(a.facing, 0.0)
	if tracks != null:
		var off := Vector2(tracks.focus.x - a.pos.x, tracks.focus.z - a.pos.z)
		if off.length() < float(AiRules.SPECIES[a.kind].sight):
			to = off
	if _in_pit(a, look, views):
		return
	var side := look.side
	_turn(look, to, views)
	look.way = PixelView.screen_dir(to).normalized()
	_pass(look, side, views)


## Whether animal `a` is in a pit (Wildlife's trap: the state "pit", kept through a blow it strikes from there): it is drawn
## from the front then, looking up at us over the rim, which hides the long side of it.
func _in_pit(a, look: Look, views: int) -> bool:
	if not a.state in ["windup", "bite"]:
		look.in_pit = a.state == "pit"
	if look.in_pit and views >= 2:
		look.view = FRONT
	return look.in_pit


## Turns animal `a` the way it moved since it was last drawn, and counts its walk.
func _went(a, look: Look, flip: float) -> void:
	var d := Vector2(a.pos.x - look.last.x, a.pos.z - look.last.z)
	var rise: float = a.pos.y - look.last.y
	look.last = a.pos
	if look.leaping and a.hop > LEAP_TURNED or Time.get_ticks_msec() < look.turns_at \
			or a.state == "run" and not a.moving and look.side != 0.0:
		# Falling back from a fall it drops tail first and does not turn round in the air; one waiting under the fall
		# keeps its nose to it, however the others jostle it.
		return
	var moved := d.length()
	if _in_pit(a, look, looks[a.kind].views):
		look.walked += moved if moved < JUMP else 0.0
		look.side = a.facing * flip if look.side == 0.0 else look.side
		return
	if moved < 0.001:
		if a.perched and not a.flying and absf(rise) > 0.001 and absf(rise) < JUMP:
			# Up or down a trunk (Wildlife._climb): its back to us going up, head first
			# coming down, its paws going.
			look.walked += absf(rise)
			if looks[a.kind].views >= 3:
				look.view = BACK if rise > 0.0 and not looks[a.kind].spec.flies else FRONT
		if look.side == 0.0:
			look.side = a.facing * flip
		return
	if moved < JUMP:
		look.walked += moved
		look.along = d / moved if look.along == Vector2.ZERO else look.along.lerp(d / moved, 1.0 - exp(-moved / WAY_EASE)).normalized()
	var views: int = looks[a.kind].views
	if a.tack >= Tack.CARTED:
		_steer(a, look, d, views)
		return
	var s := PixelView.screen_dir(d)
	if a.flying and looks[a.kind].wings != null:
		var turn := fposmod(s.angle() / (PI * 0.25), 8.0)
		var off := absf(fposmod(turn - look.octant + 4.0, 8.0) - 4.0)
		if off > OCTANT_KEEP:
			look.octant = int(roundf(turn)) % 8
	# Not every shove or turn of its way at once: the way it goes in the last of its steps.
	look.way = s.normalized() if look.way == Vector2.ZERO else look.way.lerp(s.normalized(), 1.0 - exp(-moved / WAY_EASE))
	var side := look.side
	_face_along(look, look.way, views)
	_pass(look, side, views)
	if look.side == 0.0:
		look.side = a.facing * flip


## Turns `look` of `views` views to look along `s` over the screen; near a diagonal it keeps the view it has.
static func _face_along(look: Look, s: Vector2, views: int) -> void:
	if views >= 2 and absf(s.y) > absf(s.x) * TURN_BIAS:
		look.view = FRONT if s.y > 0.0 or views < 3 else BACK
	elif absf(s.x) > absf(s.y) * TURN_BIAS or views < 2:
		look.view = SIDE
	if absf(s.x) > 0.05 * s.length():
		look.side = signf(s.x)


## `look` faced the other way (`side`) before: it turns about through its front, or its back if it goes away from the camera.
static func _pass(look: Look, side: float, views: int) -> void:
	if views >= 3 and look.view == SIDE and side != 0.0 and look.side != side and look.flip != 0.0:
		look.pass_view = BACK if look.way.y < 0.0 else FRONT
		look.pass_till = Time.get_ticks_msec() * 0.001 + PASSES


## Animal `a` in the shafts moved by `d` (world xz): the cart comes round by CART_TURNS at most, and it faces the way the cart goes.
func _steer(a, look: Look, d: Vector2, views: int) -> void:
	var way := heading(a)
	var most := minf(d.length(), JUMP) * CART_TURNS
	look.heading = way.rotated(clampf(way.angle_to(d), -most, most)).normalized()
	_face_along(look, PixelView.screen_dir(look.heading), views)


## The way the cart behind animal `a` goes (world xz, a unit long).
func heading(a) -> Vector2:
	var look: Look = _looks.get(a)
	if look == null:
		return Vector2.RIGHT
	if look.heading == Vector2.ZERO:
		# Put to it as it stands on the screen.
		look.heading = {FRONT: -PixelView.up, BACK: PixelView.up}.get(look.view, PixelView.right * (-1.0 if look.side < 0.0 else 1.0)).normalized()
	return look.heading


## The way animal `a` faces on the screen: "n", "s", "e", "w".
func way_of(a) -> String:
	var look: Look = _looks.get(a)
	if look == null:
		return "e"
	return "s" if look.view == FRONT else "n" if look.view == BACK else "w" if look.side < 0.0 else "e"


## The frame of its row animal `a` shows now.
func _frame(a, look: Look, beat: float, now: float) -> int:
	var k: Kind = looks[a.kind]
	_in_pit(a, look, k.views)
	# The leap out of the water comes last of all, past the death, as a horse's frames under its rider (astride).
	var frames: int = k.frames - k.leap - k.ends
	var walk: int = k.walk
	if k.leap > 0 and a.hop > 0.0:
		look.idle = 0
		look.change_at = now
		return frames + mini(int(a.hop * k.leap), k.leap - 1)
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	# The limp, the cry, the sitting, the run, the hurt and the death come last in the row (see looks).
	var run: int = k.run
	var hurt: int = k.hurt
	var tail: int = k.limp + k.cry + k.kneel + k.sit + run + hurt + k.death
	if a.moving:
		if not look.stepping:
			look.stepping = true
			look.stirs = 0
		look.step_at = now
	if look.bowed > 0 and (a.flying or a.hop > 0.0 or a.state in RUNS or a.state in FIGHTS or look.hurt_at >= 0.0 or look.cry_at >= 0.0):
		look.bowed = 0
	if look.hurt_at >= 0.0 and hurt > 0:
		# Flinching at a blow (_flinch_step): its hurt frames one after another.
		var at := int((now - look.hurt_at) / HURT_FRAME)
		if at < hurt:
			look.idle = 0
			look.change_at = look.hurt_at + (at + 1) * HURT_FRAME
			return frames - hurt - k.death + at
		look.hurt_at = -1.0
		look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
	if a.state == "freeze" and spec.freezes == "dead" and k.death > 0:
		# It plays dead.
		look.idle = 0
		look.stepping = false
		look.change_at = now
		return frames - 1
	var coils: bool = k.coils and a.state in ["warn", "windup", "bite"]
	var lies: bool = k.sit > 0 and a.state in ["rest", "freeze"] and not a.moving and not a.flying
	var broods: bool = lies and a.on_eggs()
	if look.on_eggs != broods:
		look.on_eggs = broods
		_put(a, look)
	if k.kneel > 0:
		if look.knelt < 0:
			# First seen: as it is.
			look.knelt = k.kneel if lies or coils else 0
		elif (lies or coils) and look.knelt < k.kneel or not lies and not coils and look.knelt > 0:
			if a.state in ["windup", "bite"]:
				look.knelt = k.kneel if coils else 0
			elif a.state in RUNS or a.state in FIGHTS and not k.coils or a.flying:
				look.knelt = 0
			else:
				# On its way to the ground, or up from it.
				look.idle = 0
				look.bowed = 0
				look.stepping = false
				if now >= look.pose_at:
					look.pose_at = now + (KNEEL_FRAME * 0.5 if k.coils else KNEEL_FRAME)
					look.knelt += 1 if lies or coils else -1
				look.change_at = look.pose_at
				return frames - run - hurt - k.death - k.sit - k.kneel + clampi(look.knelt - (1 if lies or coils else 0), 0, k.kneel - 1)
	if lies:
		# Lying down: on its eggs, awake, in its first sitting frame, asleep in its last. Whether it sits on
		# eggs may change as it lies there (RemoteWildlife.tended): looked at again in a while.
		look.idle = 0
		look.stepping = false
		look.change_at = now + SIT_AGAIN
		return frames - run - hurt - k.death - (k.sit if broods else 2 if k.breathes and posmod(int(now / BREATH) + a.id, 2) == 0 else 1)
	if look.cry_at >= 0.0:
		# Crying out (cry): its frames one after another, while it stands in peace.
		var gone := now - look.cry_at
		if gone < look.cry_time and not a.moving and not a.flying and not a.state in FIGHTS:
			look.idle = 0
			var one := look.cry_time / k.cry
			if spec.call_beat > 0.0:
				one = spec.call_beat
			look.change_at = look.cry_at + (floorf(gone / one) + 1.0) * one
			if spec.call_beat > 0.0:
				return frames - tail + k.limp + int(gone / one) % k.cry
			return frames - tail + k.limp + mini(int(gone / one), k.cry - 1)
		look.cry_at = -1.0
		look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
	if a.state == "peek" and k.cry > 0:
		# Up out of the earth for a look and back again (WildlifeCaves): the frames of its cry, once.
		if look.peek_at < 0.0:
			look.peek_at = now
		look.idle = 0
		look.stepping = false
		look.change_at = now
		return frames - tail + k.limp + mini(int((now - look.peek_at) / (Wildlife.PEEK_TIME / k.cry)), k.cry - 1)
	look.peek_at = -1.0
	if a.flying and walk > 0:
		look.idle = 0
		# posmod: an instance id may be negative, and % of a negative number is negative,
		# which picked frames off the end of the sheet (another view's), so a flyer seemed
		# to spin in the air.
		var own: float = beat + fposmod(a.id * 0.37, 1.0)
		var glides := SOARS if spec.soars and a.state == "wander" else GLIDES
		if spec.mass >= GLIDER_MASS and a.state != "flee" and fposmod(own + a.id, GLIDE_BEATS) >= GLIDE_BEATS - glides:
			return 1 + walk / 4
		return 1 + int(own * walk) % walk
	if a.hop > 0.0 and walk > 1:
		look.idle = 0
		look.stepping = false
		if walk > 2:
			return 1 + mini(int(a.hop * walk), walk - 1)
		return 1 if a.hop > 0.2 and a.hop < 0.8 else 2
	var hop: int = k.hop
	if spec.flies and spec.get("hop", 0) <= 0 and walk > 0 and not spec.hangs:
		# A flyer that does not hop (a butterfly) sits still with its wings still, and now
		# and then opens and shuts them a few times (at rest, then the first beat).
		look.idle = 0
		if look.flutter_end == 0.0:
			if now < look.change_at:
				return 0
			look.flutter_end = now + _rng.randf_range(SIT_FLUTTER.x, SIT_FLUTTER.y)
		if now < look.flutter_end:
			look.change_at = now + 1.0 / SIT_FLAP_RATE
			return 1 + posmod(int(now * SIT_FLAP_RATE), walk)
		look.flutter_end = 0.0
		look.change_at = now + _rng.randf_range(SIT_GAP.x, SIT_GAP.y)
		return 0
	var attack: int = k.attack
	if attack > 0 and a.state in ["windup", "bite"]:
		# Making ready, turned to the one it goes for, the last frame of that held; then the blow, its last frame held.
		look.idle = 0
		var ready: bool = a.state == "windup"
		if look.bite_at < 0.0 or look.readies != ready:
			look.bite_at = now
			look.readies = ready
		look.change_at = now
		var gone := now - look.bite_at
		if ready:
			if a.after_me:
				_look_up(a, look, k.views)
			elif look.view == SIDE and not _in_pit(a, look, k.views):
				# At another (a cat at a mouse): the way it came at it, never at the player who stands by.
				_turn(look, Vector2(a.facing, 0.0), k.views)
			if k.warns > 1:
				# It paws the ground.
				return frames - tail - attack + int(gone / WARN_FRAME * 2.0) % k.rears
			return frames - tail - attack + mini(int(gone / (k.windup * REARS_IN / k.rears)), k.rears - 1)
		var blows: int = attack - k.rears
		return frames - tail - blows + mini(int(gone / (Wildlife.blow_time(spec) / blows)), blows - 1)
	look.bite_at = -1.0
	if look.bowed > 0 and k.bow > 0 and not a.state in ["drink", "eat"] and (a.moving or a.state in ["alert", "spent"]):
		# Its head comes up as it starts off.
		return _bow(k, look, false, now)
	if attack > 0 and a.state == "warn":
		# Warning one off: turned to them, crouched, its first attack frame, or those of its warning over and over.
		_turn(look, Vector2(a.facing, 0.0), k.views)
		look.idle = 0
		look.change_at = now
		return frames - tail - attack + int(now / WARN_FRAME) % k.warns
	if a.state == "spent":
		# Out of breath after its blow.
		look.idle = 0
		look.change_at = now
		return 0
	if a.state == "alert":
		# Its head up, still, turned to the one who came near.
		_look_up(a, look, k.views)
		look.idle = 0
		look.change_at = now + ALERT_LOOK
		# A sentry stands up to look, as it does before it whistles.
		return frames - tail + k.limp if spec.sentry and k.cry > 0 else 0
	if attack > 0 and a.state == "spar" and not a.moving:
		# At another male, turned to it, its blows one after another, theirs at the same moment.
		_turn(look, Vector2(a.facing, 0.0), k.views)
		look.idle = 0
		look.stepping = false
		look.change_at = now
		return frames - tail - attack + mini(int(fposmod(now, SPAR_ROUND) / SPAR_FRAME), attack - 1)
	if a.state in ["drink", "eat"] and not a.moving:
		# Its head down at the water or its meal, turned to it: the frames its species names (`graze`), else its idle ones over and over.
		var down: Array = spec.get("graze", [])
		_turn(look, Vector2(a.facing, 0.0), k.views)
		look.idle = 0
		look.change_at = now + DRINK_FRAME
		if k.bow > 0:
			look.stepping = false
			return _bow(k, look, true, now)
		if down.size() == 2 and down[1] > 0:
			return down[0] + int(now / DRINK_FRAME) % int(down[1])
		var some := frames - 1 - walk - hop - attack - tail
		return 0 if some <= 0 else 1 + walk + int(now / DRINK_FRAME) % some
	if a.moving and hop > 0 and spec.flies:
		# Hopping about on the ground: crouched, up (the last frames), sitting.
		look.idle = 0
		look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
		if spec.get("walks", false):
			# A flyer that walks on the ground (the grouse): its hop frames are steps, two a
			# round of the walk, as a walker's.
			var stride := 0.25 + 0.3 * clampf(0.5 + spec.mass / 80.0, 0.5, 1.0)
			return frames - tail - attack - hop + int(look.walked / stride * maxf(hop / 2.0, 1.0)) % hop
		var at := int(look.walked / HOP_STEP * (hop + 1)) % (hop + 1)
		return 0 if at == hop else frames - tail - attack - hop + at
	if k.fish and a.state == "run" and not a.moving and walk > 0:
		# One of a run waiting under a fall holds itself against the current, its tail going.
		look.idle = 0
		look.change_at = now + 1.0 / HOLD_RATE
		return 1 + posmod(int(now * HOLD_RATE) + a.get_instance_id(), walk)
	if a.moving and k.fetching > 0 and (a.tack == Tack.HOLDS or a.state == "carry"):
		look.idle = 0
		look.stepping = false
		look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
		return k.frames - k.petted - k.fetching + int(look.walked / k.stride * k.fetching) % k.fetching
	if a.moving and walk > 0 and not spec.flies:
		# Two steps a round of the walk, however many frames it has; a round of the run
		# RUN_ROUND of those.
		look.idle = 0
		look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
		if k.limp > 0 and a.limps:
			return frames - tail + int(look.walked / k.stride * k.limp) % k.limp
		if run > 0 and a.state in RUNS:
			return frames - run - hurt - k.death + int(look.walked / (k.stride * RUN_ROUND) * run) % run
		return 1 + int(look.walked / k.stride * walk) % walk
	if look.stepping and walk > 0 and not spec.flies and not k.fish and not a.hop > 0.0:
		var at := _settle(a, look, k, now)
		if at >= 0:
			return at
	if k.root > 0 and a.state == "root" and not a.moving:
		look.idle = 0
		look.stepping = false
		look.change_at = now + ROOT_FRAME
		return k.frames - k.petted - k.root + int(now / ROOT_FRAME) % k.root
	if k.petted > 0 and now < look.petted_till and not a.moving:
		look.idle = 0
		look.stepping = false
		look.change_at = now + PET_FRAME
		return k.frames - k.petted + int(now / PET_FRAME) % k.petted
	if k.sits_up > 0 and a.state == "sit" and not a.moving:
		look.idle = 0
		look.stepping = false
		if k.washes > 0:
			# Its tail's tip goes slowly; then it washes a while.
			look.change_at = now + WASH_FRAME
			var turn := posmod(int(now / WASH_FRAME) + a.id * 7, WASH_ROUND)
			var calm := k.sits_up - k.washes
			return k.frames - k.ends + (calm + turn % k.washes if turn >= WASH_FROM else turn / 3 % maxi(1, calm))
		look.change_at = now + WAG
		return k.frames - k.ends + int(now / WAG) % k.sits_up
	look.stepping = false
	var idles := frames - 1 - walk - hop - attack - tail
	if idles <= 0 or now < look.change_at:
		return look.idle
	if k.bow > 0 and k.idle_times.is_empty():
		return _stand(k, look, 1 + walk + idles, now)
	if not k.idle_times.is_empty():
		# One idle animation, each frame for a time of its own.
		var next := look.idle - walk if look.idle > 0 else 0
		if next >= mini(idles, k.idle_times.size()):
			look.idle = 0
			look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
			return 0
		look.idle = 1 + walk + next
		look.change_at = now + k.idle_times[next]
		return look.idle
	if k.idle_anim:
		# One idle animation: played through now and then, back to standing.
		if look.idle == 0:
			look.idle = 1 + walk
		elif look.idle < walk + idles:
			look.idle += 1
		else:
			look.idle = 0
			look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
			return 0
		look.change_at = now + IDLE_FRAME
		return look.idle
	if look.idle != 0:
		look.idle = 0
		look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y)
	else:
		var pick := _rng.randi_range(0, idles - 1)
		look.idle = 1 + walk + pick
		var hold: Vector2 = IDLE_LONG if pick == idles - 1 and idles > 1 and not spec.flies else IDLE_HOLD
		look.change_at = now + _rng.randf_range(hold.x, hold.y)
	return look.idle


## The frame of `look`, of kind `k`, that stopped in the middle of a step: it goes on till its feet are under it (one that goes in
## leaps, till it has landed); -1 once it stands.
func _settle(a, look: Look, k: Kind, now: float) -> int:
	var t := fposmod(look.walked / k.stride, 1.0)
	var on := t + SETTLES * clampf(now - look.step_at, 0.0, 0.05)
	look.step_at = now
	look.change_at = now
	var ends: Array = [1.0] if k.bounds != Vector2.ZERO else FEET_UNDER
	for end: float in ends:
		if t <= end + 0.02 and on >= end - 0.04:
			look.walked = fposmod(end, 1.0) * k.stride
			look.stepping = false
			look.change_at = now + _rng.randf_range(FIRST_IDLE.x, FIRST_IDLE.y)
			_put(a, look)
			return -1
	look.walked = on * k.stride
	if k.bounds != Vector2.ZERO:
		_put(a, look)
	if k.limp > 0 and a.limps:
		return k.frames - k.leap - k.ends - k.limp - k.cry - k.kneel - k.sit - k.run - k.hurt - k.death + int(fposmod(on, 1.0) * k.limp)
	return 1 + int(fposmod(on, 1.0) * k.walk) % k.walk


## The frame of `look`, of kind `k`, whose head goes `down` to the ground, or up from there: a frame every BOW_FRAME, then those
## at the ground at random, each for a while of its own.
func _bow(k: Kind, look: Look, down: bool, now: float) -> int:
	if now >= look.pose_at or not down and look.bowed > k.bow:
		if down and look.bowed > k.bow:
			look.chews = (look.chews + _rng.randi_range(1, maxi(1, k.lows - 1))) % k.lows
			look.pose_at = now + _rng.randf_range(CHEWS.x, CHEWS.y)
		else:
			look.bowed += 1 if down else -1
			look.chews = 0
			look.pose_at = now + BOW_FRAME
	look.change_at = look.pose_at
	look.idle = 0 if look.bowed == 0 else k.low + look.chews if look.bowed > k.bow else k.low - k.bow - 1 + look.bowed
	return look.idle


## The frame of `look`, of kind `k` with frames of its head going down, standing in peace: now and then it lowers its head and
## keeps it there a while, or stirs (its tail, its head up); `past` is the frame past its idle ones.
func _stand(k: Kind, look: Look, past: int, now: float) -> int:
	if look.bowed > 0:
		var frame := _bow(k, look, now < look.bowed_till, now)
		if look.bowed == 0:
			look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y) * 0.5
		return frame
	var first := k.low + k.lows
	var stirring := past - first
	if look.stirs > 0:
		look.stirs -= 1
		look.change_at = now + STIR
		if look.stirs == 0:
			look.idle = 0
			look.change_at = now + _rng.randf_range(IDLE_GAP.x, IDLE_GAP.y) * 0.5
			return 0
		look.idle = first + look.stirs % maxi(1, stirring - 1) if look.stir == 0 else 0
		return look.idle
	if stirring <= 0 or _rng.randf() < GRAZES_OFTEN:
		look.bowed_till = now + _rng.randf_range(GRAZES.x, GRAZES.y)
		return _bow(k, look, true, now)
	if stirring > 1 and _rng.randf() < 0.6:
		# Its tail to and fro.
		look.stir = 0
		look.stirs = STIRS
		look.idle = first
		look.change_at = now + STIR
		return look.idle
	# Its head up for a while.
	look.stir = 1
	look.stirs = 1
	look.idle = past - 1
	look.change_at = now + _rng.randf_range(IDLE_HOLD.x, IDLE_HOLD.y) * 1.5
	return look.idle


## Shows frame `shown` (Kind.shown) of animal `a` on its sprite: a fish's
## drawn over it after the water too (its material_overlay).
func _show(a, sprite: MeshInstance3D, shown: int) -> void:
	var k: Kind = looks[a.kind]
	# Set only on a change: each write re-pairs the sprite with its lights, and a fire's or a torch's
	# kept shadow was drawn again every frame (ShadowRefresh).
	var m := k.material(a.tint, shown)
	if sprite.material_override != m:
		sprite.material_override = m
	if k.tack != null:
		_show_tack(a, k, shown)
	var over := k.over(a.tint, shown)
	if over != null or sprite.material_overlay != null:
		sprite.material_overlay = over
	if k.fish and over == null:
		# Out of the water: at its own height, nothing of the water over it.
		sprite.basis.y.y = 1.0


## What animal `a` wears laid over its frame `shown`: a picture of its own, so any coat may wear it.
func _show_tack(a, k: Kind, shown: int) -> void:
	var look: Look = _looks.get(a)
	if look == null:
		return
	if a.tack < Tack.CARTED:
		look.heading = Vector2.ZERO
	if a.tack == Tack.BARE:
		if look.tack != null:
			look.tack.visible = false
		return
	if look.tack == null:
		look.tack = _laid_over(look.sprite, k)
	look.tack.visible = true
	look.tack.material_override = k.tack.material(0, k.tack.shown(mini(a.tack - Tack.SADDLED, k.tack.wools - 1), (shown / k.frames) % k.views, shown % k.frames))


## A picture laid over `sprite` of kind `k`, as big as it: turned with it, it casts no shadow of its own.
static func _laid_over(sprite: MeshInstance3D, k: Kind) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.mesh = k.mesh
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.layers = sprite.layers
	card.custom_aabb = sprite.custom_aabb
	sprite.add_child(card)
	return card


## Draws animal `a` under its rider at `at`, going `way` on the screen ("n", "s", "e", "w"), at a gallop or not, `delta`
## seconds after the last time: by the way it covered, no frames of its own ones it stands or walks in alone. Gives how many
## pixels the rider sits up over the ground and to which side (over the screen), and how far it is in a round of its steps
## (0..1). [] when it is not drawn here. One put to a cart is driven, not ridden: it faces the way the cart goes, in its own frames.
func astride(a, at: Vector3, way: String, gallops: bool, delta: float) -> Array:
	var look: Look = _looks.get(a)
	if look == null:
		return []
	var k: Kind = looks[a.kind]
	var spec: Dictionary = k.spec
	if not look.ridden:
		look.ridden = true
		look.last = at
		look.idle = 0
		look.on_eggs = false
	var went := Vector2(at.x - look.last.x, at.z - look.last.z)
	var moved := went.length()
	look.last = at
	look.rests = 0.0 if moved > 0.0005 else look.rests + delta
	if moved < JUMP:
		look.walked += moved
	var driven: bool = a.tack >= Tack.CARTED
	if driven:
		if moved > 0.0005:
			_steer(a, look, went, k.views)
	else:
		look.view = {"n": BACK, "s": FRONT}.get(way, SIDE)
		look.side = -1.0 if way == "w" else 1.0
	a.moving = look.rests < RIDE_RESTS
	a.pos = at
	a.fresh = false
	_put(a, look)
	if absf(_fitted.get(look.sprite, INF) - look.sprite.position.y) > FIT_SLACK:
		_fit(look.sprite)
	var side := look.view == SIDE
	# From the front and from behind one under a rider has frames of its own.
	var own: bool = side or driven or k.ridden == 0
	var last := k.frames - k.ridden
	var frame := 0 if own else last
	var up: int = spec.seat_up + (0 if side else 1)
	# As its own walk and run go (_frame): two steps a round of the walk, RUN_ROUND of those a round of the run.
	var round := look.walked / (k.stride * (RUN_ROUND if gallops else 1.0))
	if a.moving and gallops and k.run > 0:
		var i := int(round * k.run) % k.run
		frame = (last - k.hurt - k.death - k.run + i) if own else last + 1 + k.walk + i
		up += _seat(spec.seat_run, i)
	elif a.moving and k.walk > 0:
		var i := int(round * k.walk) % k.walk
		frame = 1 + i if own else last + 1 + i
		up += _seat(spec.seat_walk, i)
	var shown := k.shown(a.wool, look.view, frame)
	if shown != a.frame:
		a.frame = shown
		_show(a, look.sprite, shown)
		var over: bool = look.view == FRONT and not own
		if over:
			if look.head == null:
				look.head = _laid_over(look.sprite, k)
			look.head.material_override = k.head(a.tint, frame)
		if look.head != null:
			look.head.visible = over
	var sx := look.side if side else 1.0
	if sx != look.flip:
		look.flip = sx
		look.sprite.basis.x.x = sx
	_lay_over(a, look, look.view, Time.get_ticks_msec() * 0.001)
	return [up, -int(spec.seat_back) * int(look.side) if side else 0, fposmod(round, 1.0)]


static func _seat(ups: Array, i: int) -> int:
	return int(ups[i]) if i < ups.size() else 0


## How much nearer the camera the rider of animal `a` is drawn for the ground it goes over (_lay_over): as its back, as far to
## the sides as they reach.
func rider_lift(a) -> float:
	var look: Look = _looks.get(a)
	if look == null:
		return 0.0
	var lift := PixelView.sprite_incline(look.sprite)
	return lerpf(lift.y, maxf(lift.y, maxf(lift.x, lift.z)), minf(1.0, RIDER_HALF / looks[a.kind].wide))


## A hoof of animal `a` under its rider comes down as it goes along `dir` (world xz): its print.
func tread(a, dir: Vector2, left: bool) -> void:
	_on_stepped(a, a.pos, dir, left, clampf(0.5 + AiRules.SPECIES[a.kind].mass / 80.0, 0.5, 1.0))


## Shows or hides animal `a` whole (the player's own under a view from their eyes).
func hide_ridden(a, hidden: bool) -> void:
	if _looks.has(a) and _looks[a].sprite.visible == hidden:
		_looks[a].sprite.visible = not hidden


## Its rider got off animal `a`: it is drawn as any other again.
func alone(a) -> void:
	var look: Look = _looks.get(a)
	if look == null or not look.ridden:
		return
	look.ridden = false
	look.sprite.visible = true
	if look.head != null:
		look.head.visible = false
	a.frame = -1
	a.fresh = true


## How wide and how tall the body drawn in the first frame of picture `tex` (of
## `frames` frames side by side, `rows` one under another) is, in world units: its opaque pixels. An animal's
## drawn shadows are as big (see FireShadows._cast_all), so a new one needs no size.
## `img`: the picture as image_of gives it, if already read.
static func body_size(tex: Texture2D, frames: int, rows := 1, img: Image = null) -> Vector2:
	if img == null:
		img = image_of(tex)
	if img == null:
		return Vector2(tex.get_width() / frames, tex.get_height() / rows) / PixelView.PIXELS_PER_UNIT
	var w := img.get_width() / frames
	var h := img.get_height() / rows
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x, y))
	if hi.x < 0:
		return Vector2.ZERO
	return Vector2(hi - lo + Vector2i.ONE) / PixelView.PIXELS_PER_UNIT


## How far the bodies drawn in the first frames of the first `views` rows of picture `img` reach to the farther side of the
## frame's middle, in world units.
static func reaches(img: Image, frames: int, rows: int, views: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(views)
	if img == null:
		return out
	var w := img.get_width() / frames
	var h := img.get_height() / rows
	for v in views:
		var used := img.get_region(Rect2i(0, v * h, w, h)).get_used_rect()
		if used.size.x > 0:
			out[v] = maxi(w / 2 - used.position.x, used.end.x - w / 2) / PixelView.PIXELS_PER_UNIT
	return out


## Texture `tex` as an image to read pixels of, decompressed; null if it has none.
static func image_of(tex: Texture2D) -> Image:
	var img := Pictures.image_of(tex) if tex != null else null
	if img != null and img.is_compressed():
		img.decompress()
	return img


## The colours tufts off a species struck take (Effects.tufts): those of its standing
## side view (the first frame of row `row` of picture `img`, `frames` frames by
## `rows` rows) but the darkest COAT_OUTLINE of its pixels (the outline, the eye), picked
## at COAT_PICKS of the way from the darkest left to the lightest, most common first.
static func coat_colors(img: Image, frames: int, rows := 1, row := 0) -> PackedColorArray:
	var w := img.get_width() / frames
	var h := img.get_height() / rows
	var seen := []
	for y in h:
		for x in w:
			var c := img.get_pixel(x, row * h + y)
			if c.a > 0.5:
				seen.append(Color(c.r, c.g, c.b))
	var out := PackedColorArray()
	if seen.is_empty():
		return out
	seen.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	var first := int(seen.size() * COAT_OUTLINE)
	var left := seen.size() - first
	for at: float in COAT_PICKS:
		var c: Color = seen[mini(first + int(at * left), seen.size() - 1)]
		if not out.has(c):
			out.append(c)
	return out


## The sprite drawn for animal `a`, or null.
func sprite_of(a) -> MeshInstance3D:
	return _sprites.get(a)


## The materials the fish are drawn with over the water (IceView gives them the ice).
func fish_materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for kind in looks:
		for over: Array in looks[kind].overs:
			for m: ShaderMaterial in over:
				out.append(m)
	return out


## How deep under the water surface fish `a` swims as drawn (world units), -1 for one
## not drawn or not a fish.
func depth_of(a) -> float:
	var look: Look = _looks.get(a)
	return look.depth if look != null else -1.0


## Whether animal `a` is a bird of the flocks (its species' `aloft`) not in the air: on the water it leaves a wake (FishSplashes).
func floats(a) -> bool:
	return not a.flying and looks.has(a.kind) and looks[a.kind].wings != null


## Where animal `a` breathes out (AirEffects): [its muzzle (world units, unsheared), the
## way it faces (world xz), how high over its feet the muzzle is], high in its body and ahead of
## its middle the way it is drawn facing; empty while it is not drawn or shows its back.
func muzzle(a) -> Array:
	var look: Look = _looks.get(a)
	if look == null or look.view == BACK:
		return []
	var body: Vector2 = looks[a.kind].body
	var high := body.y * 0.7
	var at := look.sprite.position + Vector3(0.0, high, 0.0)
	if look.view == FRONT:
		var toward := Vector2(-PixelView.up.x, -PixelView.up.y)
		return [at + Vector3(toward.x, 0.0, toward.y) * 0.05, toward, high]
	var ahead := PixelView.right * look.side
	return [at + Vector3(ahead.x, 0.0, ahead.y) * body.x * 0.45, ahead, high]


## Whether animal `a` is drawn leaping out of the water (its picture has the frames of it).
func leaps(a) -> bool:
	return looks.has(a.kind) and looks[a.kind].leap > 0


## Where the tail of fish `a` beats the way it is drawn (FishSplashes): world units, its own place while it is not drawn.
func tail(a) -> Vector3:
	var look: Look = _looks.get(a)
	if look == null:
		return a.pos
	# Seen from above it swims up the picture (BACK) or down it (FRONT).
	var ahead := PixelView.right * look.side if look.view != FRONT and look.view != BACK else PixelView.up * (1.0 if look.view == BACK else -1.0)
	return a.pos - Vector3(ahead.x, 0.0, ahead.y) * looks[a.kind].body.x * TAIL_AT


## Animal `a` (of the copy) is struck by one standing at `from` (world units): it flinches
## in `delay` seconds, as the blow lands (Controls._did: one's own blow, the server's reply
## names the animal), a blow of `power` 0..1 past a plain one.
func flinch(a, delay: float, from: Vector3, power := 0.0) -> void:
	var look: Look = _looks.get(a)
	if look == null or _blows.size() >= BLOWS_MOST:
		return
	_blows.append([delay, look, from, power])


## The animal with `id`, gone from the copy before the reply naming one's own blow came
## (Controls._did: the blow killed it), is struck in `delay` seconds: its body, still
## waiting to fall, falls as the blow lands.
## Its tufts come off as the blow lands too (Effects.tufts), struck from `from`.
func felled(id: int, delay: float, from := Vector3.INF, power := 0.0) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for b in _dying:
		if b.beast == id and now < b.dies_at and b.dies_at != INF:
			b.dies_at = now + maxf(delay, 0.0)
			if from.is_finite():
				_coat_off(b.kind, b.tint, b.at, from, maxf(delay, 0.0), power)


## The kind of the beast `id` whose body is about to fall, "" for none (FightFx).
func kind_of_dying(id: int) -> String:
	for b in _dying:
		if b.beast == id:
			return b.kind
	return ""


## The beasts whose death the blow landing now brings stand white for `seconds`, then fall (FightFx.freeze). Whether there is one.
func finish(seconds: float) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	var any := false
	for b in _dying:
		if b.dies_at != INF and absf(b.dies_at - now) < 0.1:
			b.white_from = minf(b.white_from, now)
			b.dies_at = now + seconds
			_draw_body(b, now)
			any = true
	return any


## Animal `a` struck (null: the bodies about to fall) stands still in its flinch for `seconds` (FightFx).
func hold(a, seconds: float) -> void:
	if a != null and _looks.has(a):
		_held_still[_looks[a]] = [seconds, Vector3.INF]
		return
	var now := Time.get_ticks_msec() * 0.001
	for b in _dying:
		if b.dies_at != INF and absf(b.dies_at - now) < 0.1:
			b.dies_at += seconds


## Animal `id` ran upon the spear of one standing at `from` (Protocol.SPITTED).
func ran_on_spear(id: int, from: Vector3) -> void:
	for a in _looks:
		if a.id == id:
			flinch(a, 0.0, from)
			_tufts(a, from, 0.0)
			return


## Tufts of fur or feathers come off animal `a` (of the copy) struck from `from`, in
## `delay` seconds (Effects.tufts).
func _tufts(a, from: Vector3, delay: float, power := 0.0) -> void:
	_coat_off(a.kind, a.tint, a.pos + Vector3(0.0, a.lift, 0.0), from, delay, power)


func _coat_off(kind, tint: int, feet: Vector3, from: Vector3, delay: float, power := 0.0) -> void:
	if effects == null or not looks.has(kind):
		return
	var k: Kind = looks[kind]
	if k.coat == "none" or k.coat_colors.is_empty():
		return
	var up := minf(BLOW_HEIGHT, k.body.y * COAT_MIDDLE)
	effects.tufts(feet + Vector3(0.0, up, 0.0), k.coat, k.coat_colors[k.worn if k.worn >= 0 else posmod(tint, k.coat_colors.size())], from, delay, power)


## Animal `a` cries out now for `lasts` seconds (Voices; 0: unheard, CRY_TIME): one with frames of its cry shows them
## if it stands, seen from its side when they are drawn from there alone.
func cry(a, lasts := 0.0) -> void:
	var look: Look = _looks.get(a)
	if look == null or looks[a.kind].cry <= 0:
		return
	look.cry_at = Time.get_ticks_msec() * 0.001
	look.cry_time = lasts if lasts > 0.0 else CRY_TIME
	look.change_at = 0.0
	if looks[a.kind].cry_aside and not a.moving:
		look.view = SIDE


## Animal `a` was stroked just now: a cat arches its back with its eyes shut.
func pet(a) -> void:
	var look: Look = _looks.get(a)
	if look == null or looks[a.kind].petted <= 0:
		return
	look.petted_till = Time.get_ticks_msec() * 0.001 + PETTED
	look.change_at = 0.0
	if not a.moving and not a.state in ["rest", "freeze"]:
		look.view = SIDE


## A blow aimed at world point `at` by one standing at `from` lands in `delay` seconds
## (Others: another player's work, so nothing new goes over the net): the animal drawn
## there flinches, if one is (see FLINCH_SLACK). A point inside a solid cell (a trunk
## chopped, the ground dug) is no blow at an animal.
func struck_at(at: Vector3, delay: float, from: Vector3) -> void:
	if not at.is_finite() or _blows.size() >= BLOWS_MOST:
		return
	if world != null and world.is_solid(floori(at.x / CELL), floori(at.y / CELL), floori(at.z / CELL)):
		return
	var best: Look = null
	var best_d := FLINCH_SLACK
	for look in _shown:
		var a = look.animal
		if not a.near or a.aloft():
			continue
		var d: float = (a.pos + Vector3(0.0, BLOW_HEIGHT, 0.0)).distance_to(at)
		if d > best_d:
			continue
		var reach: float = STRIKE_REACH + Wildlife.radius(AiRules.SPECIES[a.kind]) + FLINCH_SLACK
		if Vector2(a.pos.x - from.x, a.pos.z - from.z).length() > reach:
			continue
		best = look
		best_d = d
	if best != null:
		_blows.append([delay, best, from, 0.0])


## The blows landing and the animals flinching this frame: a flinching one's picture is
## put where it stands, moved by its jerk and shake and flashed red; put back when done.
func _flinch_step(delta: float) -> void:
	for i in range(_blows.size() - 1, -1, -1):
		var b: Array = _blows[i]
		b[0] -= delta
		if b[0] > 0.0:
			continue
		_blows.remove_at(i)
		var look: Look = b[1]
		_tufts(look.animal, b[2], 0.0, b[3])
		if not _looks.has(look.animal):
			# Gone by then (the blow that killed it).
			continue
		var from: Vector3 = b[2]
		var a = look.animal
		var s: Vector2 = PixelView.screen_dir(Vector2(a.pos.x - from.x, a.pos.z - from.z))
		look.flinch_side = 1.0 if s.x >= 0.0 else -1.0
		if not _flinching.has(look):
			_flinching.append(look)
		# The time since it landed, once this frame's is added below.
		look.flinch = -b[0] - delta
		look.flinch_power = b[3] * clampf(SHOVED_KG / maxf(1.0, float(AiRules.SPECIES[a.kind].mass)), SHOVED_LEAST, 1.0)
		if looks[a.kind].hurt > 0:
			# Its hurt frames from now on (_frame).
			look.hurt_at = Time.get_ticks_msec() * 0.001
			look.change_at = 0.0
	var right := Vector3(PixelView.right.x, 0.0, PixelView.right.y) / PixelView.PIXELS_PER_UNIT
	for i in range(_flinching.size() - 1, -1, -1):
		var look := _flinching[i]
		var a = look.animal
		var still: Array = _held_still.get(look, [])
		if not still.is_empty():
			if not still[1].is_finite():
				still[1] = a.pos
			still[0] -= delta
			look.flinch = maxf(look.flinch, 0.0)
			if still[0] <= 0.0:
				_held_still.erase(look)
		else:
			look.flinch += delta
		var px := Vector2.ZERO
		var red := 0
		if look.flinch < Flinch.lasts(look.flinch_power):
			px = Flinch.px(look.flinch, look.flinch_power)
			px.x *= look.flinch_side
			red = Flinch.red(look.flinch)
		else:
			_flinching.remove_at(i)
		if red != PixelView.sprite_flash(look.sprite):
			PixelView.flash_sprite(look.sprite, red)
		var stands: Vector3 = a.pos if still.is_empty() else still[1]
		look.sprite.position = PixelView.snap(stands + GroundShift.way(stands) + Vector3(0.0, a.lift, 0.0)) + right * px.x \
			+ Vector3(0.0, px.y / PixelView.PIXELS_PER_UNIT, 0.0)


func _on_born(a) -> void:
	if not looks.has(a.kind):
		# A species the client's data does not have (a server with other data).
		return
	var sprite := MeshInstance3D.new()
	sprite.mesh = looks[a.kind].mesh
	_show(a, sprite, 0)
	# Lit by a real shadow's twin: a beast walking by a fire would redraw its cube every frame (PixelView.LAYER_MOVING).
	sprite.layers = PixelView.LAYER_MOVING
	sprite.position = PixelView.snap(a.pos + GroundShift.way(a.pos) + Vector3(0.0, a.lift, 0.0))
	add_child(sprite)
	_sprites[a] = sprite
	var look := Look.new()
	look.animal = a
	look.sprite = sprite
	look.last = a.pos
	look.side = a.facing * (1.0 if PixelView.right.x >= 0.0 else -1.0)
	look.change_at = Time.get_ticks_msec() * 0.001 + _rng.randf_range(0.0, IDLE_GAP.y)
	_looks[a] = look
	_shown.append(look)
	look.flip = look.side
	sprite.basis.x.x = look.side
	if Wildlife.dives(AiRules.SPECIES[a.kind]):
		look.depth = 0.0
		_sink(a, look)
	_fit(sprite)


## A fish swimming or leaping: how deep it is told to its picture (_sink), and the splash as it breaks the surface.
func _leap_look(a, look: Look) -> void:
	var leaping: bool = a.hop > 0.0 and looks[a.kind].leap > 0
	if leaping != look.leaping:
		look.leaping = leaping
		look.turns_at = 0 if leaping else Time.get_ticks_msec() + int(LEAP_SETTLES * 1000.0)
		look.depth = 0.0
		splashed.emit(a.pos, not leaping)
	if not leaping:
		_sink(a, look)


## Tells fish `a`'s picture how deep under the water surface (or the ice) over it it
## swims: by the sprite's scale along y past 1 (sprite_water.gdshader `whole`), set only
## when it changes by a texel row.
func _sink(a, look: Look) -> void:
	var under := 0.0
	if world != null:
		var bits: int = world.water_col(floori(a.pos.x / CELL), floori(a.pos.z / CELL))
		if bits != 0:
			var top := WorldData.top_level(bits)
			var surface: float = float(top) if world.frozen_at(floori(a.pos.x / CELL), floori(a.pos.z / CELL)) else top + world.water_top(top)
			under = maxf(0.0, surface * CELL - a.pos.y)
	if absf(under - look.depth) * PixelView.PIXELS_PER_UNIT >= 0.5 or look.depth == 0.0:
		look.depth = maxf(under, 0.001)
		_tell_depth(look)


## The sprite's scale along y of the fish drawn by `look`: how deep it swims past 1, BY_HULL more under a vessel.
func _tell_depth(look: Look) -> void:
	look.sprite.basis.y.y = 1.0 + look.depth + (BY_HULL if look.under else 0.0)


## The fish whose pictures come under a vessel are drawn behind all of it: a picture stands up from where the fish swims, so
## one beneath the hull showed over its seats. Every frame, as a boat comes over a fish that stands still too.
func _under_hulls() -> void:
	var by: Array = boats.keels() if boats != null else []
	if by.is_empty() and not _some_under:
		return
	_some_under = false
	for look in _shown:
		if look.depth < 0.0:
			continue
		var under := not look.leaping and Boats.covers(by, look.sprite.position, HULL_PAST, FISH_TALL)
		_some_under = _some_under or under
		if under != look.under:
			look.under = under
			if not look.leaping:
				_tell_depth(look)


func _on_gone(a) -> void:
	if not _sprites.has(a):
		return
	var look: Look = _looks[a]
	var sprite: MeshInstance3D = _sprites[a]
	_fitted.erase(sprite)
	_flinching.erase(look)
	_sprites.erase(a)
	_shown.erase(look)
	_looks.erase(a)
	var now := Time.get_ticks_msec() * 0.001
	if look.body == null:
		look.body = _waiting(look)
	if look.body != null:
		# It fell, and its body lies there already: it takes the sprite.
		_adopt(look.body, look, now)
	elif looks.has(a.kind) and looks[a.kind].death > 0 and a.near and not a.taken:
		# It may have fallen: its body comes with the things on the ground (show_bodies),
		# drawn as it is till then.
		_fallen.append([look, now + BODY_WAIT])
	else:
		sprite.queue_free()


## Fits the culling box of an animal's `sprite` to where the shaders draw it (sheared by
## its height), so a sprite off the screen is not drawn; even about x, as the sprite
## is mirrored to face the other way, and about z (PixelView.shade_sprite).
func _fit(sprite: MeshInstance3D) -> void:
	_fit_sprite(sprite, sprite.mesh)
	_fitted[sprite] = sprite.position.y


## Fits the culling box of `sprite` drawing `mesh` where it stands (see _fit).
static func _fit_sprite(sprite: MeshInstance3D, mesh: Mesh) -> void:
	var at := sprite.position
	var mesh_box: AABB = mesh.get_aabb()
	var box := PixelView.sheared_box(AABB(at + mesh_box.position, mesh_box.size), CULL_MARGIN + FIT_GROW + mesh_box.size.x * 0.5)
	box.position -= at
	var half := maxf(-box.position.x, box.end.x)
	# Even about z too: the sprite's scale along z (a shade, a red flash) only grows it then.
	var deep := maxf(-box.position.z, box.end.z)
	sprite.custom_aabb = AABB(Vector3(-half, box.position.y, -deep), Vector3(2.0 * half, box.size.y, 2.0 * deep))


## Whether thing `d` lying on the ground (WorldData.drops) is a body drawn here rather than
## its item's model (Props): a carcass naming a species with frames of death.
static func is_body(d: Array) -> bool:
	if d.size() < 4 or not d[3] is Dictionary or not d[3].has("body"):
		return false
	var spec: Dictionary = AiRules.SPECIES.get(str(d[3].body), {})
	return int(spec.get("death", 0)) > 0


## Draws the bodies among the things lying in chunk `key` (`list`, its WorldData.drops) as
## they are now; one no longer there was taken. One new fell just now (its beast goes
## with it, see _on_gone) and plays its death, unless the chunk `came` in view just now
## with it lying there.
func show_bodies(key: Vector2i, list: Array, came := false) -> void:
	_lay_bodies(key, list, came, Time.get_ticks_msec() * 0.001)


func _lay_bodies(key: Vector2i, list: Array, came: bool, now: float) -> void:
	if looks.is_empty():
		_build_looks()
	var was: Dictionary = _bodies.get(key, {})
	var lying := {}
	for d: Array in list:
		if not is_body(d) or not looks.has(str(d[3].body)):
			continue
		var id := [str(d[3].body), d[1]]
		if was.has(id):
			lying[id] = was[id]
			was.erase(id)
		elif not lying.has(id):
			lying[id] = _lay(d, not came, now)
	for b: Body in was.values():
		_lift(b)
	if lying.is_empty():
		_bodies.erase(key)
	else:
		_bodies[key] = lying


## Whether the body of drop `d` in chunk `key` is still falling (its death drawn, or its
## beast not gone yet): the action button waits till it lies (Controls.front_body).
func falling(key: Vector2i, d: Array) -> bool:
	if not is_body(d):
		return false
	var b: Body = _bodies.get(key, {}).get([str(d[3].body), d[1]])
	return b != null and _dying.has(b)


## Takes away the bodies of chunk `key`, gone out of view (Props.hide_drops).
func hide_bodies(key: Vector2i) -> void:
	for b: Body in _bodies.get(key, {}).values():
		_lift(b)
	_bodies.erase(key)


## A body for carcass `d` (see show_bodies); `fresh`: it fell just now.
func _lay(d: Array, fresh: bool, now: float) -> Body:
	var b := Body.new()
	b.kind = str(d[3].body)
	b.tint = int(d[3].get("tint", 0))
	b.wool = clampi(int(d[3].get("wool", 0)), 0, looks[b.kind].wools - 1)
	b.at = d[1]
	b.way = Vector2.from_angle(float(d[2]))
	_face(b)
	if fresh:
		var look := _beast_of(b)
		if look != null and _looks.has(look.animal):
			# Its beast is drawn still: it falls as it goes (_on_gone).
			look.body = b
			b.look = look
			b.dies_at = INF
			b.wait_until = now + BODY_WAIT
			_dying.append(b)
			return b
		if look != null:
			_adopt(b, look, now)
			return b
	# One whose beast was not drawn (killed out of view, or the carcass moved) lies dead.
	_own_sprite(b, now)
	return b


## The Look of the beast body `b` was: the nearest of its kind within BODY_REACH, drawn
## (without a body yet) or gone a moment ago (_fallen); null for none.
func _beast_of(b: Body) -> Look:
	var best: Look = null
	var best_d := BODY_REACH
	var near: Array[Look] = []
	for look in _shown:
		if look.body == null:
			near.append(look)
	for f: Array in _fallen:
		near.append(f[0])
	for look in near:
		var a = look.animal
		var d: float = Vector2(a.pos.x - b.at.x, a.pos.z - b.at.z).length()
		if a.kind == b.kind and d < best_d:
			best = look
			best_d = d
	return best


## A body waiting for another beast of `look`'s kind (show_bodies took the nearest drawn
## for it) that `look`, gone now, was: within BODY_REACH of it; null for none.
func _waiting(look: Look) -> Body:
	for b in _dying:
		var a = look.animal
		if b.dies_at == INF and b.kind == a.kind and Vector2(a.pos.x - b.at.x, a.pos.z - b.at.z).length() < BODY_REACH:
			if b.look != null:
				b.look.body = null
			b.look = look
			return b
	return null


## Body `b` takes the sprite of its beast (`look`, gone): drawn as it was till the blow
## that killed it lands (a blow on it still in _blows, else BLOW_WAIT for the reply that
## tells it, felled), then its death.
func _adopt(b: Body, look: Look, now: float) -> void:
	for i in range(_fallen.size() - 1, -1, -1):
		if _fallen[i][0] == look:
			_fallen.remove_at(i)
	look.body = null
	b.look = null
	if b.sprite != null and b.sprite != look.sprite:
		b.sprite.queue_free()
	b.sprite = look.sprite
	# Put back from a flinch it was in (_on_gone ended it): where it stands, not red.
	b.sprite.position = PixelView.snap(look.animal.pos + GroundShift.way(look.animal.pos) + Vector3(0.0, look.animal.lift, 0.0))
	PixelView.flash_sprite(b.sprite, 0)
	b.view = look.view
	b.side = look.side if look.view == SIDE else 1.0
	b.frame = -1
	var lands := -1.0
	for blow: Array in _blows:
		if blow[1] == look:
			lands = maxf(lands, blow[0])
	b.dies_at = now + (lands if lands >= 0.0 else BLOW_WAIT)
	b.beast = look.animal.id
	if not _dying.has(b):
		_dying.append(b)
	_fit_sprite(b.sprite, looks[b.kind].mesh)


## Body `b` on a sprite of its own, where its carcass lies.
func _own_sprite(b: Body, now: float) -> void:
	b.sprite = MeshInstance3D.new()
	b.sprite.mesh = looks[b.kind].mesh
	b.sprite.layers = PixelView.LAYER_MOVING
	b.sprite.position = PixelView.snap(b.at)
	add_child(b.sprite)
	b.frame = -1
	_draw_body(b, now)
	_fit_sprite(b.sprite, looks[b.kind].mesh)


## Body `b`'s view and side from the way its beast went, as the camera looks now.
func _face(b: Body) -> void:
	_turn(b, b.way, looks[b.kind].views)


## Turns `one` (a Body, an animal's Look) of `views` views to look along `way` over the ground, as the camera looks now.
static func _turn(one, way: Vector2, views: int) -> void:
	var s := PixelView.screen_dir(way)
	if views >= 2 and absf(s.y) > absf(s.x):
		one.view = FRONT if s.y > 0.0 or views < 3 else BACK
	else:
		one.view = SIDE
	one.side = 1.0 if s.x >= 0.0 else -1.0


## Draws body `b`'s frame of death at time `now`, the last once it is over (nothing before
## it begins), flashed white as the blow that killed it lands, then red as a flinch is (_flinch_step);
## whether it is over.
func _draw_body(b: Body, now: float) -> bool:
	if b.sprite == null:
		return false
	if now < b.dies_at:
		if now >= b.white_from and PixelView.sprite_flash(b.sprite) != PixelView.FLASH_WHITE:
			PixelView.flash_sprite(b.sprite, PixelView.FLASH_WHITE)
		return false
	var k: Kind = looks[b.kind]
	var death: int = k.death
	var f := death - 1 if b.dies_at == -INF else mini(int((now - b.dies_at) / DEATH_FRAME), death - 1)
	var red := 0 if b.dies_at == -INF else PixelView.FLASH_WHITE if whitens and now - b.dies_at < Flinch.WHITE_TIME else Flinch.red(now - b.dies_at)
	if red != PixelView.sprite_flash(b.sprite):
		PixelView.flash_sprite(b.sprite, red)
	if f != b.frame:
		b.frame = f
		b.sprite.material_override = k.material(b.tint, k.shown(b.wool, b.view, k.frames - k.ends - death + f))
		# What it wore fell off it (Riding).
		for card in b.sprite.get_children():
			if card is MeshInstance3D:
				card.visible = false
		b.sprite.material_overlay = null
		b.sprite.basis.x.x = b.side if b.view == SIDE else 1.0
		if world != null:
			PixelView.incline_sprite(b.sprite, Incline.lifts(world, b.at, k.reach[b.view], k.wide))
	return f == death - 1 and red == 0


## The bodies dying or waiting for their beasts at time `now`, and the beasts gone that
## waited for their bodies in vain (not killed, or no carcass came).
func _bodies_step(now: float) -> void:
	for i in range(_dying.size() - 1, -1, -1):
		var b := _dying[i]
		if b.dies_at == INF:
			if now < b.wait_until:
				continue
			# Its beast did not go (another of its kind stood there): it falls on its own.
			if b.look != null:
				b.look.body = null
				b.look = null
			b.dies_at = now
			_own_sprite(b, now)
		if _draw_body(b, now):
			_dying.remove_at(i)
	for i in range(_fallen.size() - 1, -1, -1):
		if now >= _fallen[i][1]:
			(_fallen[i][0] as Look).sprite.queue_free()
			_fallen.remove_at(i)


## Every body turned to the camera as it looks now.
func _turn_bodies(now: float) -> void:
	for key: Vector2i in _bodies:
		for b: Body in _bodies[key].values():
			if b.sprite == null:
				continue
			_face(b)
			b.frame = -1
			_draw_body(b, now)
			_fit_sprite(b.sprite, looks[b.kind].mesh)


## Body `b` is gone: taken up, or out of view.
func _lift(b: Body) -> void:
	_dying.erase(b)
	if b.look != null:
		b.look.body = null
		b.look = null
	if b.sprite != null:
		b.sprite.queue_free()
		b.sprite = null


func _on_stepped(a, at: Vector3, dir: Vector2, left: bool, size: float) -> void:
	if tracks != null:
		tracks.leave(at, dir, left, false, size, tracks.trails.shows(a.id))
		tracks.trample.fog.stride(at, dir, size)



## The look of animal kind `kind` (`looks`), null before one is made.
func look_of(kind) -> Variant:
	return looks.get(kind)
