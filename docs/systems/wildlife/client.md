# Shared rules, copy and drawing

Part of [Beasts](../wildlife.md). Rules by properties, the client's copy, drawing, voices.

- `src/shared/content/ai_rules.gd` — the shared rules by properties: `reaches`, `is_food`, `is_threat`,
  `is_active`; `AiRules.SPECIES`.
- `src/client/net/remote_wildlife.gd` — the beasts' copy on the client from the server's events `animal`,
  `snap`, `animal_gone`, `step` ([network.md](../network.md)): its own `Animal` with the fields the views read,
  the same signals. Over a socket a beast is told of (`animal`) when it comes near the player and let go of
  (`animal_gone`) when it is far, so the copy never holds all the world's (`PlayerLink._beasts`). There (`smooth`) the snapshots come ~10 times a second and unevenly: a beast
  glides after them (`glide`, called by `Creatures` every frame; farther than `GLIDE_MOST` — at once): the way from the last
  place told to the new one is spread over the usual time between its snapshots (`each`, learnt as they come) and a little more
  (`GLIDE_SPARE`), and the place drawn follows it on a critically damped spring (`FOLLOW`), so it sets off and stops gently and one
  late snapshot does not make it halt; in one's own world a snapshot every frame is
  taken as is. Whose a tame one is and how it is kept comes with `tame` ([yard.md](yard.md)): `owner`, `owner_name`,
  `waits`, `food`, `water`, `wants`, `stroked`, `gives`, `broods`, and the signal `tended`.
- `src/client/net/remote_actions.gd` (`RemoteActions`, extends `world_actions.gd`) — in another's world the rules the
  action button is named by, over the client's copies: it changes nothing, and whose animal it is, the rights of the
  land and the wool are read from what the server told (`Land`, `tame`). In one's own world the session's own rules answer.
- `src/client/game/creatures.gd` — draws the copy's beasts (each species a `Kind`: its picture, how its frames
  fall, and a material for each tint, view and frame, made as that frame is shown, a fish's over the
  water all at once for `IceView`; those shown of late are kept, `Frames`, a thousand at most of all the species
  together: there are 40 thousand frames, and kept for good they made the game in a browser grow by the hour): frame 0 at rest, the steps' frames by the way gone (`stride`), the
  wings' frames in the air (`FLAP_RATE` beats a second; one of `GLIDER_MASS` and more glides now and then); it sets the picture anew when the server moved the beast (`Animal.fresh`); a beast off every screen (`near`
  off) changes its picture only then. A beast struck flinches as the blow meets it (frames 3–4 of the swing):
  its picture jerks `UP` pixels up, down again over `JERK`, and `PX` pixels along the
  screen away from the one who struck, then shakes back (`HZ`, `DAMP`) and stands still after
  `TIME` (`src/client/common/flinch.gd`, people too; a strong blow shoves it farther, `SHOVE`). Meanwhile it flashes red, drawn by `sprite.gdshader` and never into the frames: wholly for
  `FLASH_HOLD`, then fading in `PixelView.FLASH_STEPS` steps till `FLASH_TIME` (`flash_step`); the step rides in
  the sprite's scale along z with the fire shadows' shade, never under 1, the culling box even about z
  (`PixelView.flash_sprite`, `shade_sprite`, `_fit`). One's own blow: `flinch` from `Controls._did` (the answer's `animal`, at `STRIKE` of the
  swing or when the shot flies past it); another player's: `struck_at` from `Others`, by the point of their
  work, as the trees' `TreeHits` (nothing new over the net): the beast drawn within `FLINCH_SLACK` of the
  point where blows land on it (`BLOW_HEIGHT` over its feet) whose striker stood within `STRIKE_REACH` of
  it; a point in a solid cell (a trunk, the ground dug) is no blow. Only the flinching ones are walked each
  frame. As the blow lands (on a beast killed too: `felled` with the striker's place) tufts of its `coat` come
  off it, fur or feathers, chips off `scales` and a `shell`, more by a strong blow, no blood (`Effects.tufts`, a few pixel tufts in its own picture's colours, picked
  once per species by `coat_colors` from the image `body_size` reads anyway). One making ready for a blow is turned to the
  player only when it is after them (`Animal.after_me`, the last of a `SNAP` entry), else the way it came at its prey. One
  swallowed or carried off (`Animal.taken`) is gone at once; any other waits `BODY_WAIT` for its body. Shots `strike-deer`,
  `strike-boar`, `tufts-boar`, `tufts-hare`, `tufts-grouse`.
- A species with `breeds` (the hens, the wolf) has the views' rows of its picture once for each breed; `Animal.tint` is the
  breed's number, its body's too. In the row after the steps, the idle ones and the attack come its cry (`call` frames,
  played by `cry` for as long as the voice sounds, `CRY_TIME` when it is not heard; cut short as it goes, warns one off (turned to the one it warns, `_turn` by `Animal.facing`) or
  bites; with `call_aside` it turns to its side for it) and sitting (`sit`: awake on its eggs first, asleep last).
- Nothing jumps from one pose to another: one that stops ends its step first (`_settle`), one that turns about shows its front or its
  back for a moment (`_pass`), its head goes to the ground and up again through its `bow` frames as it grazes and drinks (`_bow`),
  at peace it flicks its tail or looks up (`_stand`), it lies down and gets up through its `kneel` frames and breathes asleep
  (`breathes`, `BREATH`). One in leaps (`bounds`) goes ahead only while it is in the air, though the rules move it evenly (`_leap_ahead`).
  A blow, a fright or a chase cuts all of it short. A viper (`coils`) draws into its rings by its `kneel` frames to warn; a killed one
  falls through its `death` frames, `DEATH_FRAME` each.
- `src/client/audio/voices.gd` — the voices (`calls`), the cry of fright (`alarm`), the crow and the howl of a species with
  `call` frames ([audio.md](../audio.md)); what one sees of a kept animal: [yard.md](yard.md);
  `src/client/world/tracks.gd` — the prints; the trails a hunter reads: [trails.md](trails.md).
- A fish's leap (`leap`, see [data.md](data.md)): its frames by how far into it the fish is (`Animal.hop`, an even share each), drawn at their own
  height with nothing of the water over them (`Kind.in_air`), its splash and sound as it breaks the surface and as it falls back
  (`Creatures.splashed` → `WaterEffects._on_fish`); in the air and `LEAP_SETTLES` after it the fish does not turn round, and one waiting under a fall
  beats its tail on the spot (`HOLD_RATE`). An animal that glided less than a pixel since its picture was put is not put
  again (most fish, most frames). Shot `salmon-run`.
- A fish by a vessel (`Creatures._under_hulls`: within `HULL_PAST` of a hull, `Boats.keels`, `covers`) is drawn under all of it, the rower
  and the oars too: a fish's picture stands up from where it swims, so one beneath the hull showed over the seats. Its sprite is told by
  `BY_HULL` more in its scale along y, and `sprite_water.gdshader` lays it right under the surface, in depth only.
- On a slope or half in the water by a bank a beast's flat picture stood in the ground with its uphill half: its depth is that of the
  middle of its feet. `Creatures._lay_over` asks the ground along its length (`src/client/game/incline.gd`: a rise steeper than `WALL` is a
  wall or a roof and lifts nothing) and draws the ends of the picture nearer the camera by as much, its depth alone
  (`PixelView.incline_sprite`, `shaders/sprite_incline.gdshaderinc`): anew after `AGAIN_AFTER` of its way, a turn or `AGAIN_IN` seconds. The
  lifts ride in the first two numbers of the sprite's z axis, so an animal's sprite is mirrored and scaled by its `basis`, never by
  `scale`. Bodies are laid so too, and a rider goes nearer with the horse (`rider_lift`).
- The fish on the water (`src/client/view/effects/fish_splashes.gd`, held by `WaterEffects`; [camera-effects.md](../rendering/camera-effects.md)): a leap's
  splash and the plunge back, a small dip where a common fish jumps (`leaps(a)`: one with no `leap` of its own), where one flees
  (`state` `flee`) and where a leister's points go in, and a small wake behind the tail (`Creatures.tail`) of one swimming no deeper
  than `WAKE_DEEP` near the view's middle: a piece of it every `WAKE_STEP` of its way, none within `WAKE_CLEAR` of a hull.
- The line and its float, one's own and another player's: `src/client/view/models/fishing_line.gd` (`FishingLine`, held by the figure) draws the line
  (white, with a one-sided translucent dark edge so it shows over any water, `shaders/fishing_line.gdshader`) from the rod's tip
  (`SpriteSheet.tips`) to the top of the float, tighter at a bite (`SAG_BITE`), taut with the float pulled under (`SAG_TAUT`); it is laid
  anew only when an end of it, its sag or the view changes. At night it is as dim as the sky (`light`, down to `NIGHT` with no moon; the
  user's word: not so white at night), by a torch or a fire warm and light: the shader's `sky`, and the lamps' `fog_glow`. A kite's
  string (`KiteView._draw_cords`) is lit by the same shader. The float is its child `bob` (`src/client/view/models/fishing_float.gd`,
  `FishingFloat`): it lies quite still (the user's word), and while a fish bites goes by the poses of `BITE`, 12 a second for the 2.5 s of
  `Fishing.BITE`: bobs, is pulled under and aside, comes up leaning, is pulled under again; let go, it bobs once more (`SETTLE`). A pose is
  a cell of `assets/fishing_float.png` (`tools/art/animals/fishing_float.py`, a row for each of the four floats): how far it leans, how many
  rows deeper it is; what is over the water and what is under it are cells of their own, the one under drawn dim. Both are one MultiMesh
  with `particle.gdshader`, as the fish's splashes, so the first cast builds no shader. The rings and the splashes round it are
  `WaterEffects`' own (`_watch_float`: `FishingFloat.made`), and it is lit as they are, never below `DARKEST`.
- **A bird of the flocks in the air** ([rules.md](rules.md) «The flight of the flocks»; a species with `aloft`, `Creatures.Wings`) has a picture
  of its own there, `sprites/creatures/<aloft>.png`: a row for each of five ways it goes on the screen (the other three are those
  mirrored), then as many of its shadow from above; in a row its beats, a glide, the beats of coming down with its feet out. By `state`:
  `wedge` beats (each bird `WAVE` frames after the one before it, with `glides` a glide now and then), `glide` glides, `brake` and `patter`
  touch the water every `FEET_STEP` (`touched` → `WaterEffects._on_feet`: drops, a splash as it sits down). It keeps the view it has till its
  way is `OCTANT_KEEP` of an eighth of a turn off it.
  - High over the ground it is out of focus, as what is close before the lens (the user's ask 2026-12-23): `_focus`, from `SHARP_UNDER`
    0.8 units up by `BLUR_RISE` pixels a unit, `BLUR_MOST` 4.4 at most, by a material of its own (`sprite_soft.gdshader`); coming down it
    sharpens as it nears the ground. The height it is drawn for follows its own no faster than `OVER_EASE`: over a tree it would jump.
  - Its shadow then is not in the map of the sun's shadows but a soft one of `FlockShades` (`src/client/view/light/flock_shades.gd`;
    [shadows-shaders.md](../rendering/shadows-shaders.md)), softer than the bird.
  - Swimming it leaves a wake all its way (`floats`, `FishSplashes._wake_behind`). Shots `flight-*`.
- A leister thrust, one's own and another player's, is the figure's work `thrust` with the tool in its hands as any other's
  ([figure.md](../character/figure.md)); its splash comes where the server says the points come down (`WaterEffects.thrust`).
- A cast net (`CastNet`, `src/client/view/models/cast_net.gd`), one's own and another player's: its way through the air, open on the water and
  back to the hand is `NetCast`'s, the server's own, begun as the figure lets it go; `net_cord` colours it, `net_wide` is its width. The
  hand is empty while it is out (`Player.net_away`), the figure pulls three times. Another's is told by the place of their line alone, as a float is.
  Its splashes, as it falls, at each pull and as it leaves the water, are `WaterEffects._watch_net`'s.
