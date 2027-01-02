# Camera, quality, light and effects

Part of [The picture](../rendering.md). Files: the view, the camera, auto quality, CRT, sky, particles and effects.

**Files**
- `src/client/common/pixel_view.gd` — the low-resolution picture and the 3/4 view: `shear(pos)`, `view_ray`,
  `set_view(turn, tilt)`, `world_dir` / `screen_dir`, `light_range`, the safe area, layers (`LAYER_*`).
- `src/client/view/camera/camera_rig.gd` — SubViewport and the camera. The 3D view's image is graded at its own size (optimization row 20, SHADERS-5A): `graded` (a TextureRect in `graded_vp`, the 3D viewport under it) draws it with `grade.gdshader` and the container only scales the result up; while an effect needs the screen's own pixels (the tube, `sway`/`trip`/`dream`, the blur behind a menu, the drops, the snow and the rainbow on the glass) `_place_grade` moves the material back onto the container, every screen pixel as before. The camera: a turn by steps of 45° (holding turns it
  smoothly, releasing brings it to a step; the view glides to a step on a damped spring, `ease_to`: about
  `TURN_TIME` 0.16 s, never faster than `TURN_SPEED`, its pace carried over when taps in a row add steps), a tilt by steps `TILT_STEP`: `STEEPER` (3) up and `LOWER` (4)
  down, a cell's wall 2..16 px at a top of 8 px (decision 150). The camera glides after the player (`cam_target`; `lift` screen pixels lower, so the player shows higher, while a window at the bottom of an upright phone would cover them, `Hud.lift_view`), and after their height more slowly (`eye_y`, `ease_eye`: `EYE_EASE` 2.5 a second, at most `EYE_LAG` 1 unit behind), so a step down off a bank does not jerk the picture where in the 3/4 view the drop adds to walking south. While the view turns or tilts, the picture's pixel grid runs through a point by the player, `PixelView.grid_origin` (the world's origin at rest; `_grid_start` puts it by the eye on the rest view's grid, `_grid_follow` moves it after the eye by whole pixels, `_grid_settle` slides it onto the next step's grid in at least `GRID_SETTLE` 0.25 s): the screen plane turns about the world's origin, so counted from there the camera's snap and each tree's foot took a new fraction of a pixel each frame and every tree jumped a pixel to and fro against the ground. A teleport or coming back to life puts the view
  over the player with `jump_to_player`: the view is set up anew (`look_at_player`, every chunk's culling box
  fitted again) only when it is not already turned and tilted as set (WA-034). The arrows and the keys `[` `]` turn the world
  towards the arrow. Two fingers on the world (`src/client/input/touch/camera_gestures.gd`, queue 2м item 1; only with the setting
  «Two-finger camera» `camera_gestures` on, off by default; not on the interface,
  nor in the perspective views, nor while the build mode turns a carried thing) turn the view with them past `TURN_SLOP`
  10° (`twist_start`/`twist_by`/`twist_end`: the turn follows the fingers, the culling boxes held `SPIN_AHEAD` the way
  they turn, fitted again when they turn back; lifted, it glides to the nearest step) and, pinched or spread by
  `PINCH_STEP` 1.25, zoom it a step (`zoom_by`): the graphics setting «Scale» `pixel_scale` itself steps along
  `Settings.PIXEL_SIZES`, a choice by hand (`auto_quality` off), written `SAVE_DELAY_MS` after the last step. While the
  gestures are on, a finger's press on the world waits `CameraGestures.WAIT_MS` (150 ms) before it acts (`hold`, `due`,
  `let_go` from `Controls`; a quick tap acts as it lifts): a second finger in that time makes it a gesture and the press
  never acts, nor does the finger left down after it. Left alone for `IDLE_TIME` (a minute: no key, tap or mouse, the player standing;
  `wake` from `main.gd`'s `_input`) the view itself slowly circles round the player (`drift_rate`, up to
  `DRIFT_RATE`, a turn in 1.5 minutes); any input brings it back, the short way, to the turn it was left at (`turn_steps` and the setting `camera_turn` stay as set while it drifts), and the next minute alone starts it again; the minute counts from the start of play, not behind the loading screen. Only a real move
  counts: a key or the stick held, the feet `IDLE_SLACK` along the ground from where they stood (not afloat or
  in a vessel), a mouse move of `IDLE_MOUSE` px or more; a body bobbing a hair at a time or a stray mouse event
  used to reset the minute for good. Without sleep
  (`Vitals.SLEEPY`) the picture swims instead (`drowsiness` → `sway` of `grade.gdshader`: waves, a faint
  second image, darkening edges). After a glowing mushroom (`Vitals.visions`) it swims harder still
  (`visions` → `trip`: stronger waves and rings from the middle, the picture breathing, red and blue split
  apart, a colour-turned second image, colours running round the wheel, teal and violet edges; fades over
  the last `TRIP_FADE` seconds). A puffball's spores in the eyes (`Vitals.spores`) move it by the same waves,
  rings and breathing (`CameraRig.spores.x`) with no colours, under the soft glow's blur at full strength,
  `SPORES_REACH` times wider (`spores.y`: on in `SPORES_IN` seconds, off over the last `SPORES_OUT`).
- The first-person view (the test setting «Вид от первого лица» in «Тестирование → Отладка»,
  `Settings.first_person`, acted on in `CameraRig.update` → `set_first_person`): a perspective camera at the
  eyes (`EYE` 1.6 above the feet, `FOV` 70°, `FAR` 60), turned by `look_by` (yaw `look_yaw`, pitch `look_pitch`
  within `PITCH_MAX` 80°; the camera cross turns it by 45° and tilts it by `TILT_STEP`). `PixelView.set_first_person(yaw)`
  sets no shear (`view_slope` 0, `squash` 1) and `view_up` along the look, so the sprites face the camera and the
  culling boxes are fitted once; `stand_tall` keeps a quad as it is at slope 0; a crown's flat bundle
  (`leaves.gdshader`) stands up facing the camera, but within `FP_FLAT_NEAR` (2 units) over the head it stays
  flat, a roof of leaves. The figure draws only its shadow (`Player.set_drawn`) and faces the look
  (`Player.look_way`); a small cross marks the middle (`crosshair`). `Sky._first_person_sky`: the background is
  the sky's colour and a depth fog of it from `FIRST_PERSON_FOG` (14..30 units) hides the edge of the chunks
  built, in a thick ground fog grey and from `THICK_FOG_SEEN` (2..14), the fog on the ground itself then no more than
  `FIRST_PERSON_GROUND_FOG`; the edge fog over unbuilt chunks (`EdgeHaze`) and the level cut are off. Picking uses the camera's own
  rays (`first_person_ray`, `image_of`, `screen_of`). The swipes: `src/client/input/touch/look_swipe.gd`.
- The perspective view (the test setting «Перспектива» next to it, `Settings.perspective`, an index of
  `CameraRig.ORBIT_FOVS`: off, 30°, 50°, 70°; `set_view_mode(fp, fov)`, the first-person view wins): the same
  perspective camera and unsheared world, but put `orbit_distance()` back from a point `ORBIT_AIM` over the feet
  (eased by `eye_y`), so the ground across the picture is about as long as in the usual view, looking down
  `ORBIT_PITCH` 45° (the camera cross turns by 45° and tilts within `ORBIT_PITCH_MIN..MAX`). The figure is drawn
  and the controls are the usual ones (no swipes, no cross). `CameraRig.perspective` is true in both views: what
  goes by the oblique picture asks it (picking rays, the death look, the earth layers of the cut, which stay off;
  a roof or a level button still cuts), what goes by the eyes asks `first_person`. With a perspective camera
  `sprite.gdshader` and `sprite_xray.gdshader` lean a body's card back along the camera's up about its foot, so
  it shows its whole height. The depth fog begins `orbit_distance()` farther. A playtest: the pixel grid does
  not hold in it (a texel is no longer one pixel), so edges shimmer when the view moves.
- While the character lies dead the grade also draws a death's look round the body (`death_*` of
  `grade.gdshader`, led by `DeathFx`, [character.md](../character.md)): dusk, sepia with a dithered vignette,
  rings, night with a warm patch, fog in four dithered steps and so on, all by world pixels.
- Behind a system window (the pause menu, the settings and «Тестирование», the knowledge book, the interface gallery —
  the group `Hud.SYSTEM_MENU` — or the main menu over the world; not the bag, chests or the map) the picture
  blurs and darkens: `Hud._process` (it runs while the game is paused) calls `CameraRig.ease_menu_blur`, which
  eases `menu_blur` of `grade.gdshader` in over `MENU_BLUR_IN` (0.5 s) and out over `MENU_BLUR_OUT` (0.2 s).
  Not on the settings' «Графика» (`SettingsMenu.shows_world`: a change there is looked at in the world) and not
  under the main menu's painted landscape. The blur reads `crt_view` (the low-res picture, linear; `Crt.apply`
  always binds it) in 16 taps that together weigh every pixel within `MENU_REACH` (`menu_blurred`): taps set
  apart with gaps between them (the two rings before) let lone pixels through, which showed as a ripple;
  `MENU_DARK` darkens it. There is one darkening only: the pause's shade is clear (it only stops taps), and a kit
  window's shade fades away as the world blurs (`Shade.world_blur`, `over_blur`: 0.55 → 0).
  Once the blur is whole over the paused game on this device (`Hud.world_covered`; not over a server's game, whose
  world goes on, but for a card on the whole screen, `Hud.card_covers`; nor on «Графика»), the 3D view is no longer drawn (`Main._still_behind_menu`, from the tree's
  `process_frame`, which comes while paused): it is drawn once more, then `UPDATE_DISABLED` keeps its last picture,
  which the grade pass goes on blurring, so a menu frame costs no world drawing (optimization row 8, UIAUDIO-1A). A
  view resized meanwhile is drawn once at its new size; unpaused, `Main._process` draws it again. Only the shaders'
  own motion behind the blur (water, grass) stops.
- Culling boxes (`PixelView.sheared_box`, `box_views`): a node's `custom_aabb` holds what it draws once
  sheared in every view of `box_views`. At rest that is the view shown; on a step's glide the views on the way
  (`BOX_STEP` apart); while the turn is held or the view drifts, only `SPIN_AHEAD` (45°) ahead, fitted again
  (`_spin_on`) once the view gets there. Boxes for the whole way round grew each chunk's by its heights'
  shear all round (ground at 12–20 units): 356 chunk parts in view instead of 91 (134 with the window), twice
  the draw calls in the phone's browser. An animal's sprite is fitted again only when its height changes by
  `Creatures.FIT_SLACK` (the shear moves a box by its height alone).
- `src/client/ui/settings/auto_quality.gd` — «Quality → Auto» (Graphics, on by default; a preset saved before it
  becomes Auto, a mix of one's own stays): Main calls `update` every frame of the game, it counts the frames on
  the clock in windows of 5 s (not the loading, the shader warm-up, the menu, the death screen, frames over
  250 ms, nor a game the tests and tools run: Main not the current scene) and moves the graphics settings
  along `STEPS` (high → «Shadow quality» low, without the lights' and the plants' real shadows → sun rays →
  heat shimmer (= medium) → ground fog → pixel 1.25 → 1.5 → shadows off → effects (= low); never up to
  «very high» shadows): two windows below 28 FPS (80 % of the cap if lower) a step
  down, at once after 2.5 s under 60 % of that (`SEVERE`), a minute at 50 FPS (90 % of the screen rate or the player's
  own FPS limit if lower, never the «steady» cap) a try up; a slow window in the
  next 20 s takes the try back and sets `auto_ceiling`. Each step is told by a toast and in the F3 panel's
  full view. Any graphics setting by hand (`Settings.set_value`, a preset) turns it off. The same windows feed the
  frame pace.
- `src/client/view/shaders/frame_pace.gd` — «FPS limit → steady» (Graphics, `Settings.FPS_LIMITS`: none, steady, 20, 30, 40,
  45, 60; files saved before with none/30/60 are taken over by `fps_steps_default`; optimization row 23): a device
  that cannot keep the screen's rate shows frames for 1, 2, 3 refreshes in turn; steady holds them to a divisor of
  the screen's rate (`Engine.max_fps`: Android's swap interval, the browser's skipped callbacks, a computer's wait).
  Under 80 % of the rate a window holds the frames to the highest divisor it reached; a held window under 90 % of its
  cap goes a divisor lower; after 6 windows held the next divisor up is tried for a window, kept if reached, else the
  wait doubles (to 48). The screen's rate is the system's, in the browser the highest usual rate the frames' spacing
  came near. AutoQuality judges against the screen's rate, so the graphics do not climb against the cap. Beside it,
  a computer's «VSync» (`vsync`: on, adaptive, off; `Settings.set_vsync` gives only a change, so the benchmark's
  «vsync off» holds).
- `src/client/view/camera/crt.gd` — three settings of «Graphics», any mix of them works: «Screen effect» (key `crt`: off,
  soft CRT, old CRT, VHS tape, LCD, dark LCD, ink drawing; `LOOKS`), «Palette» (key `palette`: none, NES, 1 bit, CGA, lilac; `PALETTES`) and «Pixel size»
  (key `retro_pixel`: 1×, 2×, 4×; `PIXELS`). Saved screen effects 4..6 of the first build (#726) turn into a palette
  with 2× pixels (`Settings.load`). All of it is counted in the colour-correction pass (`grade.gdshader`), with no pass of
  its own; the interface on top stays sharp.
  The old screen (parameters `crt_*`) goes by the screen's pixels
  (the shifts — by the screen's long side, the bend — by the diagonal, the mask's stripes are wider on a dense
  screen, so in portrait and in landscape it is the same): scan lines with
  interlacing, the glow of bright pixels (8 samples of the world's picture with linear filtering,
  `crt_view`), split channels, the tube's curvature, a vignette, flicker, an aperture grille; the «old» one
  also has a rolling light band, the «cassette» — a jitter of lines, colour blurred along a line, a band of
  interference at the bottom and noise. The picture's position on the
  screen for the curvature is given by `CameraRig.update` every frame (`Crt.frame`).
  Big pixels (`retro_px`) lie on the world's grid (`view_origin`, `big_pixel`, so they do not crawl as the view
  glides); without the tube each is one filtered tap of `crt_view` at its middle (its middle four averaged), under
  the tube its first pixel. A palette (`retro`) brings the colour to it after the grade, before the tube's lines,
  with a 4×4 ordered dither by big pixels: NES — 55 colours, the colour made richer (×1.6) and looked up in
  `assets/nes_lut.png` (a 32³ grid of the nearest by eye, made by `tools/art/make_nes_lut.py`); 1 bit — black and white,
  the brightness stretched and put in five steps (black, three patterns, white) so a surface keeps one even
  pattern; CGA — black, cyan, magenta, white, the two nearest colours mixed by the dither in the same five steps.
  For 1 bit and CGA the night's darks are lifted by a gamma (`retro_lift`, set by `Sky._update_grade` from
  `sky_light`), else the world is all black outside a fire's light.
  Lilac (`RETRO_LILAC`, the user's picture 2026-12-27) goes by brightness alone: six tones from black through violet and
  lilac to cream (`lilac.gdshaderinc`), along a curve of its own by day and by night (`lilac_color`, by `retro_lift`).
  The LCD looks (`Crt.LCD`, the user's pick 2026-12-26: the always-on screen's outlines on a pocket game's screen) are
  played in two colours. `CameraRig.set_look` sets the global `aod_flat` to 2: the 3D shaders then draw each thing in one
  flat tone, lit and shadowed as ever, in red alone, and the number of the thing and of its face in green and blue
  (`lcd_look` in `common.gdshaderinc`; fog and embers join the red; plain grass is thinned to `LCD_TUFTS`, the crowns'
  see-through window is cut clean, mirrors, window glow and sun rays are left out, for blended over they would mix the
  numbers). `lcd_ink.gdshader` makes black and white of it on the small picture: a line where the number changes (light on
  the dark), dots by the tone on the world's grid, the player in full with a rim round them. `lcd.gdshader` paints it on
  the container in the two colours with the soft shadow under the ink. Both stand in for `grade.gdshader`, so its effects
  (the visions, a death's look, the drops and the frost on the glass, palettes, big pixels) do not show with them, but the
  photo's filters and the menu's dark do; from the always-on screen's black half on the grade is back
  (`CameraRig.show_aod`). The inverted look is dark by day and turns plain where little of the sky's light comes, at night
  and in caves (`Crt.LCD_NIGHT`), so it stays dark there and a torch lights. Shots `lcd-*`.
  The ink drawing (`Crt.INK_DRAWING`) is the same two passes with `lilac_on`: `lcd_ink.gdshader` gives the lilac palette's
  colours itself (cream paper, lilac dots in the shade, violet lines, violet ground with lilac lines in the dark, the
  player in black) and `lcd.gdshader` shows them with no shadow or grain. Shots `lilac-*`, `ink-*`, the novelty «ink drawing».
  Two more settings beside them, off by default and not in the presets: «Chromatic aberration» (key `chroma`,
  `Crt.set_chroma`): red and blue apart over the whole picture, `CHROMA.x` (0.5) of its pixels sideways and
  `CHROMA.y` (2.5) more outwards in a corner, growing with the cube of the distance from the middle (`chroma` in
  `grade.gdshader`, read from the filtered `crt_view` so half a pixel blends); «Soft glow» (key `soft_glow`: off, weak,
  strong; `Crt.set_glow`, `SOFT_GLOWS` 0.3 and 0.6): the strong drink's blur, faint, evenly more from the middle out
  to every edge of the screen (the distance by each axis, so a phone's sides as its top; one reach of the taps, so
  a regular pattern does not ripple), and the bright
  parts glowing a little (8 taps of `crt_view`). Both work on the small picture as on the screen, with or without the
  tube.
- `src/client/view/camera/tilt_shift.gd` — «Tilt shift» (key `tilt_shift`: off, weak, strong; `LEVELS`, the user's picks
  2026-12-26; off by default, not in the presets): the world sharp in a band across the middle of the screen and blurred
  towards its top and bottom; the strong one also makes the colours richer. Two passes of `tilt_blur.gdshader` (across,
  then down) over the 3D view's small picture, each a viewport between the view's and the graded one's (`across` in
  `down`: a viewport inside another is drawn first), switched off with the setting. `CameraRig.image_texture` gives the
  grade and `crt_view` their picture instead of the view's, so everything of the grade works over it, and the drops, the
  frost and the interface stay sharp. The blurred pixels melt together on the way up to the screen, in one linear tap
  (`tilt_uv` in `tilt.gdshaderinc`): in `tilt_glass.gdshader` on the container, or in the grade while it runs there; a
  palette or big pixels keep theirs square. An LCD look and the always-on screen go without it (their lines are found by
  the picture's own colours). Shot `fx-tilt-shift`, the benchmark's novelty «tilt shift».
- `src/client/view/light/sky.gd` — light, colour correction, ground fog, puddles, weather on screen for
  `game.clock`; the ground fog (`_update_fog`: the weather's, the morning's, a swamp's mist; `fog_at` in
  `common.gdshaderinc`, the setting «Fog», an even haze in the grade without it) lies as thick round the player as
  anywhere, with no clear ring (the user, 2026-12-25): they see where they go by the way it parts behind them
  (`fog_ways.gd`, below). It hides their own figure as all about it (the user, 2026-12-25: with half of it they stood
  out of the fog), but a quarter less in the dark, so that they find themselves, and any figure by half where the fog
  glows round a torch or a fire, or they would be lost in the glow (`FOG_IN_THE_DARK`, `FOG_IN_A_GLOW` in
  `sprite.gdshader`); `puddle_ice` — on a frosty night (the air round the player by `Warmth.air` below `PUDDLE_FREEZE`) a
  crust of ice grows over the puddles from their shallow rims in `PUDDLE_ICE_DAYS` and melts back above
  `PUDDLE_THAW` (by about noon after a clear spring night): `puddles.z`, drawn by `world.gdshader` as pale milky ice
  with white rime and cracks up to `PUDDLE_ICE_REACH` into the puddle; no splash (`puddle_at`) and no mirror on it;
  `ice_pin` for shots (`puddles-ice`, `puddles-ice-thaw`); `hoarfrost` — the morning's hoarfrost (the global
  `hoarfrost`, `Sky.hoarfrost_target`): after a clear night whose coldest at sunrise (the air now less the cooling
  left, `Warmth.daily`) is below `HOAR_FREEZE`, it grows from `HOAR_EVENING` to sunrise and melts from `HOAR_MELT.x`
  to `HOAR_MELT.y` of the sun's time (late morning); clouds (`HOAR_CLOUDS`) and anything falling keep it off, a change
  eases over `HOAR_EASE_DAYS`; in the last days of autumn (`Clock.frost_soon`, the warning before winter takes the
  unripe crops) a night colder than `HOAR_WARN_BELOW` leaves at least `HOAR_WARN` of it, clouds or not; `hoar_pin` for
  shots (`hoarfrost`, `hoarfrost-half`, `hoarfrost-fences`, `beds-frost`). Drawn as
  `HOAR_COLOR`: `grass.gdshader` drains and pales the plants toward `HOAR_TINT` and whitens each blade's top texel
  (one more fetch of the plant texture, only while there is frost); `tree_volume.gdshader` the bushes' leaves with
  nothing over them in the drawing; `leaves.gdshader` the rims of leaf bundles; `world.gdshader` the open edges of
  tops, the courses of roof tiles (`relief_deep`), a wall's top texel under the open sky and the tops of things of
  voxels (fences), and on bare ground and beds the texels lighter than the one behind (a bed's ridges, one more
  fetch of the texture only while there is frost); none under a roof or by a fire; `dew` — a clear mild
  morning's dew (the global `dew`: how much lies and the sun's light; the rule is `src/shared/game/nature/dew.gd`,
  [time-weather.md](../time-weather.md)): `grass.gdshader` silvers the plants and lets drops on the blades' top texels flash
  one by one (shaken off where someone has just walked), `src/client/view/effects/dew.gd` (held by Effects) hangs the spiders' webs
  between bushes (`web.gdshader`, one MultiMesh) and the few small star glints (`Dew.GLINTS`, fewer as the dew dries: `_show_share`); `dew_pin` holds it for the benchmark and the shot
  key `dew` (shot `dew`); `diamond_dust` — the diamond dust of a hard frost
  (`Sky.diamond_dust_target`): from `DUST_FROM` degrees (all of it at `DUST_FULL`) on a calm clear sunny day, none
  under clouds (`DUST_CLOUDS`), in a wind (`DUST_WIND`) or with anything falling, easing over `DUST_EASE_DAYS`;
  `dust_pin` for shots (`diamond-dust`); drawn by `Effects.diamond` (`effects.gd` `_make_diamond_dust`): up to
  `DUST_SPECKS` 1 px specks drifting with the breeze, each flashing on and off in one of `DUST_COLORS` (two
  hard-stepped gradients), shown in share by `_show_share`; `light_side` (one of eight sides, with a margin). The ground fog glows round torches, fires and
  lamps (`fog_glow` in `common.gdshaderinc`, added by `veil`): the light's colour as bright as it burns now (dim by
  day), falling off smoothly to `FOG_GLOW_REACH` of its range, `FOG_GLOW` times the fog there; `FireShadows` writes
  the nearest lights (`light_spots`' third row, `fog_glows` of them) in any weather (`fishing_line.gdshader` lights its cords by them), none
  for a light under a roof (its fog would be outside the walls), and the fog's own colour gives way to it there (a thick
  fog by a torch turned pink). Stepped by a dither it showed as stripes under Vulkan.
- `src/client/world/eaves.gd` — the ground fog under the eaves of roofs and overhanging rock: the roof map holds the roof's
  top there, so the ground under it kept a clear strip. A column the open air reaches from the side has a code in the
  roof map's a (82..126: how far under the top its ground lies, how many cells in it is, up to `REACH`), worked out as a
  chunk is filled, a cell changes, a door swings or a window comes (`RoofMap._put_eaves`, `let_air`, `Props._let_air`);
  `fog_at` lays the fog on that ground. Walls, windows and shut doors keep it out; `world.gdshader` takes a thing's fog a
  little before its face, so a window is veiled from the yard and clear from the room.
- `src/client/view/light/fog_sea.gd` — the sea of fog: on a morning with fog (`Clock.morning_mist`, light or thick) one who
  stands `RISE` (8..11) levels over the low land round sees it filled to one level top, the heights standing out of it and
  the summit nearly clear. The low land is the lowest quarter of the coarse map of the ground (`RoofMap.low_image`) some 28 cells round,
  looked at twice a second; the top lies `FILL` levels over it, never nearer the feet than `UNDER_FEET`. It comes and goes by
  `EASE`, at once under a roof, with levels cut or in the layers' view. Only this player's picture: whoever is down there sees
  the ground's fog as ever. The shaders get `fog_fill` (the top, how much); `fog_at` lays the banks' noise on the top's own
  plane (the shear undone), so the land under it does not break them.
- `src/client/world/fog_ways.gd`, `shaders/fog_ways.gdshaderinc` — the ground fog parted behind everyone who goes through
  it, on foot, on skates, swimming or in a vessel, and blown aside round where one comes down from a jump or a fall
  (`FogWays.part`, `blow`: `LAND` world units out, `LAND_HARD` from a fall that hurts), told by the feet of the player and of
  the others (`Footfalls`, [body.md](../character/body.md)) and by the beasts' strides (`stride`, as wide as they are big).
  It opens in `OPEN` seconds, wholly from `BEHIND` back along the way and less and less from there to the feet, stays open
  for `HOLD` and has closed by `LIFE`, thinning and thickening all over. It has a sharp edge nowhere, behind the walker's
  back no more than at the sides, where it fades from the way's middle out to `RADIUS` (the user: «не такой резкий край»,
  then «еще мягче»), uneven by the fog's own noise and lit where it faces the light.
  Only the stamps are worked out here, the rest is the shader's by the clock (`fog_parted`): a texel for half a world
  unit says when it was parted, how hard, at what level and how its slope faces the light (`Sky.light_side`). Stamped
  again, a texel goes on from as far as it is open, so it never jumps. The map lies under the trodden grass's, in its picture
  (`trample_map`, from row `Trample.MAP`; its clock `trample_now`), so no shader takes a sampler more, but over the fog,
  not the ground: a way drifts with the banks (`Sky.fog_drift`). It is read by the shaders that define `FOG_WAYS`
  before `common.gdshaderinc` (the ground, grass, water, figures, trees and bushes, the shade under things: every other
  would pay for the longer text when it is built) and only while something is parted (`fog_ways`). A blade of grass reads
  it at the ground it hides on the screen, not at its root: tall ones stood dark on the fog at a way's far edge.
- `src/client/view/effects/effects.gd` — particles, campfires, the torch (an item with `light` in the hand, otherwise
  a weak glow). It is a chain of parts, each calling only itself and the parts before it (callers preload
  `effects.gd`): `effects_base.gd` (the particle helpers `_emitter`, `_ramp`, `_curve`, `_star`, `_fogged`,
  `_brightness`, and the lights anchored to the sheared world: `anchor`, `reanchor`) ← `effects_weather.gd`
  (rain, snow, sand, the wind's leaves, fireflies, pollen, lightning) ← `effects_fires.gd` (campfires, the heat
  map, lights set down, the torches' flames, `pick_shadow_fires`, the moths of `step_moths`: on a calm summer
  night in air of `MOTH_AIR` or warmer, 2–3 pale moths with beating wings flit round each of the `MOTH_SPOTS` lights
  nearest the view that draw moths (about one light in `MOTH_SHARE`, by a hash of its cell, `moths_like`; a torch in a hand by the flame) (each a quad flown by code: sudden turns, darts at the light, its own orbit and wing pace), open-air campfires, lights set down and the torch in the hand) ← `effects_sparks.gd` (`burst`, `tufts`, `puff`,
  `dust`, `sack_glow`, `lead`, `level_sparks`, `glint`) ← `effects.gd` (`_ready`, `update`, the child modules). The light of a torch/lantern in the hand stands at `HAND_TOP`
  0.75 units whatever is held (`Player.torch_height`): as high as it can be in a house two cells high and burn
  under the roof, not in it; at its flame a lantern's light hung at the knee, under the top of a step a level up,
  which it left dark to a straight edge (2026-12-05). It stands at the side of the hand that holds it
  (`Player.torch_side`, `torch_offset`; the drawn shadows go by it too) and follows the hand slowly
  (`TORCH_STEADY` 0.5 s, `_hold_torch`), so a step's swing does not shake the shadows. The flames of a light held burn at the brightest pixel of what the hand
  holds (a sheet's frame or an icon: a torch, a candle, a lantern; `SpriteSheet.spots`, made by `Figure`);
  where the figure draws the hand behind the body (seen from behind, the far hand seen from the side) its
  flame is drawn `FLAME_BEHIND` (0.3) units farther in depth alone (`Effects.flame_behind`, `behind` in
  `particle.gdshader`), so the body hides its sparks (the shots `torch-back`, `tar-torch-far`). A campfire's
  sparks start within `SPARK_START` (0.4) of its middle, about the fire's own size. The ground fog veils a fire's
  smoke fully and its flames and sparks (a torch's and a lamp's too) by half, `FLAME_FOG`, so their own light
  still shows through it (`fogged` in `particle.gdshader`, `Effects._fogged`); the weather's particles take none. Rain is carried by the wind (`Effects.rain_lean`: in a storm the drops fly
  sideways farther than they fall), and the strokes of drops are tilted along the fall (`lean` in
  `particle.gdshader`). Under snow a cell whose grass was torn out shows no white square: the turf round it
  frays into it (`tufts`, [marks.md](marks.md) «Borders between grounds»).
- `src/client/view/effects/leaf_fall.gd` (`LeafFall`, held by `Effects.leaves`) — the autumn's falling leaves and those lying under the
  trees are one thing (the user's ask, 2026-12-26). A leaf is the same picture of 3 by 3 pixels everywhere: in the air, on the ground
  (`world.gdshader`, the fallen leaves of `fragment`), on the water, off the axe, in the gale (`TreeHits.LEAF_SHAPES`). It comes off a crown that
  sheds (`_place_torn` gives `trees`: `TreeVolumes.YEAR_BARE`, `YEAR_DRY`) in the crown's colour now (`Trees.leaf_now`: a species' `autumn`), falls to
  a place under it on the grid of the ground's texels, lies there `LIES` seconds, dries and is gone among the strewn ones. One
  MultiMesh of `particle.gdshader` (`drops` 2): its way is worked out from the moment it came off (a share of `ROUND` seconds of
  `game_time`), the CPU only starts `RATE` a second by the wind's share, off the trees `NEAR` the view. The leaves on the ground take the colour of the tree over
  them: the roof map's g holds their kind (`RoofMap._litter`, `KINDS` from red to yellow, 0 under a conifer or a palm: none
  lie there), and gather over the first `Sky.LITTER_FULL` of autumn.
- `src/client/view/effects/rain_splashes.gd` (`RainSplashes`, held by `Effects.splashes`, stepped by `Sky`) — the rain where it lands (decision 323,
  items 5 and 6): drops breaking on the ground, roofs, stones and crowns (by `Clock.rain`), and those that run off the edges
  of roofs and drip off crowns in it and for a couple of minutes after (by `Clock.dripping`). Two MultiMeshes of `particle.gdshader` (`drops` 1), every
  drop worked out in the vertex shader by `game_time`; the CPU only looks for places, `BUDGET_US` a frame, anew when the
  view has moved `LOOK_MOVE` or after `LOOK_AGAIN` seconds. Which edges drip is the rules' own test (`src/shared/world/eaves.gd`), so the
  picture and the barrels agree. The dry ground under a roof ends raggedly (`wet_edge` in `common.gdshaderinc`). What comes off a crown is
  drawn nearer in depth alone (`behind` below 0 in `particle.gdshader`), never moved toward the camera, so it lands by its own tree.
- `src/client/view/effects/tree_hits.gd` (held by `Effects.trees`, made by `Main`) — a tree answers a blow of the axe:
  `hit(at, delay, from)` from `Controls._did` (one's own blow, a `Mat.LOG` hit) and from `Others` (another
  player's `chop` work with its point, so nothing new goes over the net); at `STRIKE` of the swing (frame 3 of
  the chop) the crown of the tree whose trunk is there shudders (`leaves.gdshader` and `tree_volume.gdshader` `shakes`,
  `shake_count`: up to `TreeHits.SHAKES` (8) trees and bushes, the foot of the trunk and the lean in pixels, a damped to-and-fro along the screen, first away
  from the axe; a card leans by its distance from the trunk and its height, the trunk stays) and a few leaves of
  the crown's colour drift down from its edge toward the camera (by the season's `leaf_amount`, more in
  autumn, a few needles off a conifer, none off a dead or bare tree; a pool of three emitters, off with the
  effects). A stump or a piece of wood lying struck shakes and sheds nothing (`TreeHits.crowned`): the leaves round
  it are its neighbours'; only chips fly. A strong wind (`Effects.TORN_WIND`) tears leaves off the crowns round the view in any season they
  are in leaf (`Effects.torn`, points on up to `TORN_TREES` crowns in each tree's leaf colours, the columns
  searched `TORN_ROWS` rows a frame; set toward the camera and as much higher, `TORN_FRONT`, so the upright
  pictures of the trees in front do not hide them; inside the crown's outline, `TORN_SIDE` sideways and `TORN_HIGH` of its
  levels, never over its top, pushed down so none flies up). The autumn's falling `leaves` are `leaf_fall.gd`
  (`LeafFall`, next item);
  the autumn `gale` still blows over the whole view. How many of the leaves, the gale's, the torn ones and the petals fly
  is the wind's (`Effects.wind_share` of `Clock.storm_wind` by `LEAVES_WIND`, `GALE_WIND`, `TORN_SHARE`, `PETALS_WIND`: a
  few in a calm, all at a storm; the user's ask 2026-12-15, then halved): each emitter is made for the strongest wind and
  `particle.gdshader`'s `share` hides the rest by each particle's own random (its animation offset), since setting
  `amount` starts an emitter anew. In spring the blossoming trees (`blossom` in trees.yaml) drop petals of their
  blossom's colour (`Effects.petals`, points on the fronts of up to `PETAL_TREES` nearest blossoming crowns, `PETAL_FRONT`
  toward the camera, more as the blossom goes: `PETALS_MANY`), and the fallen ones lie round each crown, shifted
  `PETAL_AHEAD` toward the camera (`Effects.petals_lying`, a MultiMesh of upright pixels drawn with `particle.gdshader`;
  `PETALS_LYING` a tree strewn `PETAL_STREW` trees a frame and kept by column, each shown once the `shown` uniform passes its
  custom data's x: `petals_lying_at`, a few in blossom, all as it goes at `Sky.BLOSSOM_END`, gone `PETALS_LIE` later;
  shots `petals-blossom`, `petals-going`). A tree gone by then (the blow that felled it) is left alone. Each blow also
  strews `BLOW_CHIPS` wood chips round the trunk, mostly toward the one who struck (`Tracks.chips`), and a felled
  tree leaves `STUMP_CHIPS` round its stump with the grass gone there (`STUMP_BARE`). A felled tree that lands
  (`_land_dust`, from `_process_falls`) throws fine specks of dust (`DUST_PX`) out sideways from the line of its trunk,
  past the edges of its lying crown and its bare trunk, fast and braking to a stop within `DUST_TIME` (the user's ask
  2026-12-07: a sharp burst from the middle, wide, small pixels; soft clouds were turned down) (`DUST_POINTS` places a
  side, the crown taken as its look's `reach` radius, more on the side toward the camera; earth's colour with a little of the ground's, of snow where snow lies, none over water; a pool of
  `DUST_EMITTERS`), and a few of its own leaves fly up off the crown (`LANDING_LEAVES` of a blow's). Shots
  `chop-tree`, `chop-tree-autumn`, `chop-spruce`; `fell-dust`, `fell-dust-winter` (four blows, the fall across the
  view, the chips a day and 1.75 days later).
- `src/client/view/effects/crown_snow.gd` (held by `TreeHits.snow`) — snow off the crowns once the trees hold snow
  (`Clock.snow` past `SNOW_FIRST`, as `tree_seasons.gdshaderinc` grows it; from `SNOW_DROPS` of it; not off the hot
  zones' trees): a burst of small white clumps (`SHAPES`, 4 px, a lightly shaded underside) and powder specks,
  turning over as they fall, clumps dropping and powder drifting (damping), at the crown's side toward the camera
  (`FRONT`, lifted as much). A burst starts no higher than the crown's top and its life is cut so the fastest clump
  ends at the ground under it (`_burst`). Under the axe (`TreeHits._land` calls `chop`, so other players' blows
  too); in a gust (`Sky.wind_now` past `GUST_WIND`, a crown round the player every `GUST_EVERY` seconds, the more
  often and the more snow (`GUST_MORE`) the stronger up to `GUST_FULL` (a blizzard), none in a calm, blown along the wind; the trees searched `SCAN_ROWS` rows a frame); brushed past (the player
  stepping onto a column under a crown within `BRUSH_REACH` of a trunk: the crown shakes lightly, `TreeHits.shake`,
  and snow comes down round them, `BRUSH_WIDE` cells each way, `BRUSH_SPREAD` degrees apart; a tree again after
  `BRUSH_AGAIN` s). Few specks (`CHOP_FLAKES` 25, `BRUSH_FLAKES` 18, `GUST_FLAKES` 12, the user's pick); a pool of
  six one-shot emitters; off with the effects, the gusts and the brushing also with «Жизнь в воздухе». The crowns'
  drawn snow stays. Shots `snow-chop-spruce`, `snow-chop-tree`, `snow-gust`, `snow-brush`.
- `src/client/view/effects/bush_brush.gd` (held by `Effects.bushes`, made by `Main`, fed by `Tracks.strode`: every stride
  near the player, the player's and the beasts') — a bush walked through (the user's pick, 2026-12-05): a bush
  whose foot is within `REACH` of the feet sways (`TreeHits.sway`: the same lean as a tree under the axe, first away
  from the walker along the screen, slower and longer, `HZ`, `DAMP`, `TIME`; a stride again within `AGAIN` keeps it
  going; `tree_volume.gdshader` leans a bush fully from `BUSH_SHAKE_RISE`, a tree from `SHAKE_RISE`) and, at most
  every `SHED_GAP` and by `SHED_CHANCE`, sheds by the weather: a puff of snow while snow lies (`Clock.snow` from
  `SNOW_FROM`), drops in and after rain (`RAIN_FROM`, `WET_FROM`), else two or three leaves of its own green toward
  `PALE` tinted by the season (none off a bush gone bare, as `leaves_left`), tossed up out of it toward the camera
  (pools of `LEAF_EMITTERS` and `SPECK_EMITTERS`; off with the effects; the sway stays). Shots
  `bushes-d40[-r][-s2][-s3-w100]` (walking east through the shrub) and `bushes-y45-m24` (north).
- `src/client/view/effects/air_effects.gd`, `water_effects.gd`, `nature_effects.gd` (held by `Effects.air`, `.water`,
  `.nature`, made by `Main`, stepped by `Sky`) — the small effects, each by its setting in «Эффекты» (`effects`
  weather and fire, `water_fx` 0/1/2, `nature_fx`, `body_fx`, `heat_fx`, `drops_fx`; off on «низкое», mirroring
  and heat off on «среднее», `Settings.QUALITIES`, `AutoQuality.STEPS`) and hidden one by one in «Что рисуется»
  (their `parts()`). AirEffects: the air trembling over the nearest fires the eye sees (not a hearth under a drawn roof or behind a wall: `ChunkStreamer.covered`, kept `COVER_KEEP` 0.5 s per fire (`_is_covered`; asked every frame it was most of the effect's cost, WA-032), a line from the fire toward the camera through the cut and the layers as drawn, `seen_through`, the same cells `Controls.pick` looks through; stronger, higher and wider the more wood is left, `fire.fuel` from `Effects.fire_strength`) and over hot ground at a clear noon, only over sand or the sea (`hot_ground`, from 30° of air; global `heat_ground`: the ground's texels move in rows by the world, `heat_wobble` in `world.gdshader` and `water.gdshader`, and what stands over it sways along, `heat_sway`: sprites by their rows, plants, crowns and things of voxels by their vertices, most at the foot) and rain on the screen's glass
  (`grade.gdshader` `heat_spots`, `heat_phase` (each fire's wave phase from its world cell; the waves run by the rows over the fire's base, so a moving view keeps their pace), `heat_haze`, `drop_state`; a jump in the water, under `SWIM_LEFT` s out of it, still counts as a swim). The rain on the glass
  (`glass_drops.gd`, the user's pick 2026-12-26): `GlassDrops` works out a few dozen drops round the edges, 30 steps a second: one lands (joining the one it hits), hangs and grows by the
  rain, runs down by jerks and aslant with the wind (`_glass_wind`) once heavier than `HEAVY`, takes up every drop it touches, leaves small ones behind and wipes a way in the mist, over which the mist is back in `WIPED` s; when the
  rain stops they dry in `DRIES` s. It draws them into one small picture, a pixel of the game's each, which `drops_at` of the grade reads with one tap; the mist (`glass_dull`, eased by `MIST_COMES`, `MIST_GOES`; none after a swim) blurs and pales the edges, in one blur with the storm's. Then a rainbow after rain (`_rainbow`, grade `rainbow`, `rainbow_at`: six bands of whole pixels on the screen's own grid, away from the sun, turned with the view, high with a low sun and low and fainter at noon, a lighter sky inside and a faint second bow; it comes as the rain thins while `Sky.after_rain` lasts, with clouds under `RAINBOW_CLOUDS`, outdoors, by day; no setting, hidden only in «Что рисуется»), the northern lights (`_aurora`, grade `aurora`, `aurora_at`, queue 2г item 22, only for beauty: two folded curtains across the top of the view, a green hem with rays up into violet, dithered by whole pixels, drifting by their own clock and sliding sideways as the view turns, a faint green over light ground below; over a biome with `aurora` (`Sky.aurora_land`, eased in) in winter once the sun's light is gone, with clouds under `AURORA_CLOUDS`, nothing falling, no fog, outdoors; a full moon dims them (`AURORA_MOON`); each night rolls its own strength or none (`Clock.northern_lights`, `AURORA_NIGHTS`, the same on every client); held on in «Эффекты экрана», hidden in «Что рисуется»; shots `aurora-tundra`, `aurora-ice`), frost on the screen (`frost_state`, `frost_at`, `frosted`, the user's pick 2026-12-26: feathers and needles of ice
  over a dulled glass, growing in from the edges, deepest in the corners, below `FROST_FROM` degrees; their picture `assets/glass_frost.png`, when each pixel grows, how bright it is, which way its thread runs and where the sun may burn on it (fans of fine threads, as on a frozen window), is drawn by `tools/art/glass/frost.py`; in the sun under an open sky it glints, `frost_shine`, `sunny_ice`: a pale gold sweeps round the fans and short white streaks flare up in a golden glow as the phone is tilted (`src/client/common/tilt.gd`: `Input.get_gravity()` in the APK, the page's `devicemotion` in a phone's browser, listened to only meanwhile), or slowly by themselves where no tilt is told: a PC, an iPhone's browser); the hotbar and the weight panel gather snow, `hotbar_snow`;
  by the same setting as the drops; drops and frost are placed on the screen's own grid, `screen_shift` from `CameraRig.update`,
  so they do not glide or jitter with the picture, breath steaming in
  a frost (puffs from a pool, `Creatures.muzzle`; each breather's air is warmer under a roof by `Warmth.ROOF` and by a fire's `Warmth.fire_heat`, and none steams in a warm room, `Warmth.warm_room`: a roof over the head going on round it with a burning fire under a roof within `ROOM_REACH`), the sun's path on the water at sunrise and sunset and the
  moon's at night (`water.gdshader` `sun_path`, `Sky.sun_height`; red with the sun before a storm, `Sky.sun_red`; only where the light reaches the water:
  `sun_reaches` looks along it for cloud shadow, ground and tree crowns in the roof map; glints fade in and out
  each on its own clock). The season's snow does not cover the ground evenly: `snow_cover` (`common.gdshaderinc`) lays it texel by texel, thin at first (`SNOW_THICKEN`), only in patches on the high spots of a noise of its own (`ground_patch` salt 17) that grow with `snow_amount` and run together into a whole white cover at about 0.6 (`SNOW_SPREAD`, `SNOW_EDGE`), shrinking back the same way in spring; the leaves fallen under the crowns in autumn and winter (`Sky` global `leaf_litter`, `world.gdshader`) lie only under the open sky like the snow: none on a house's floor, under an overhang or a cave ceiling (`roofed`), while a roof's top under a crown keeps them; the grass withers with the season (`grass_wither`, `Sky.wither_target` by `Clock.season_part`: green in summer, yellowing through autumn to `WITHER_AUTUMN`, pale straw in the first `WITHER_WINTER` of winter and all winter, green again over the first `WITHER_SPRING` of spring; `wither` in `common.gdshaderinc` drains the green of the turf tops and of the tufts, reeds by less), and as it withers the flowers and the plants with `winter: false` (`PixelTextures.sway_texel` blue) are gone one by one (`grass.gdshader`); the flowers also bloom by the season (`flower_season`, `Sky.flower_target`): none in winter, spring's (snowdrops, crocuses, cowslips, squills; `PixelTextures.season_flowers`, columns after the mods' plants, `season_flowers` of grass.gdshader) come up through the straw in the first `FLOWERS_WAKE` of spring, summer's (the engine's four) and then autumn's (asters, goldenrod, heather, yarrow) take over plant by plant in the last `FLOWERS_TURN` of spring and of summer; the terrain (`world.gdshader`) and the grass (`grass.gdshader`, tufts sink only under a patch) read it, snow over the snow line stays whole on natural ground (on a built face only the season's snow lies, as `WorldCells.peak_snow` lays none on a built cell; shots `peak-hut`, `peak-hut-winter`), and the plants standing in it are part buried (`PEAK_*` in `grass.gdshader`, the user's pick 2026-12-26: about a third of the tufts and flowers gone, moss too, the rest a few texels lower and paler; the mods' plants stay in sight, reeds, ears and crops as they were; none of it on a spot swept bare; shot `peak-grass`); at the open edge of a roof, an overhang or a cave ceiling the snow stops in a rim dithered texel by texel up to half a cell wide, as round a fire, not along the straight line between the columns, and never goes in under it (`roof_cover`, `roof_rim` in `common.gdshaderinc`, the tufts of `grass.gdshader` too); the roof over a fire burning under it (`Effects.sheltered`, b of `Effects.heat_map`) keeps its snow and hoarfrost but for small bare spots one to two and a half cells across with ragged edges where the warmth comes through, more of them nearer the fire, out to a cell further than the circle a fire melts on the ground, round on a roof's slope as on a flat top (`fire_warmth` in `ground.gdshaderinc`; the user's pick 2026-12-22, shots `roof-warm`, `roof-warm-frost`); the steps sound of snow from `Steps.SNOW_UNDERFOOT` 0.5, when the patches have nearly closed. Snow keeps the edges of the faces it covers all round, as the trees' balls of snow keep their soft outline (`edge_tone` in `world.gdshader`): a soft blue grey line away from the sun or the moon (`SNOW_OUTLINE`), a lighter one toward it (`SNOW_LIT_LINE`: white on white a light rim would not show), and the texel of a wall right under its ragged fringe of snow takes that outline too (`SNOW_FOOT`); shots `snow-edge-block`, `snow-edge-cliffs`. A material whose top is drawn in lines (roof tiles' courses, paving's joints, a boardwalk's gaps) keeps them under snow: its `snow_relief` (`materials_schema.gd`, kept in `Mat.shader_bits` from `SNOW_RELIEF_SHIFT`) is the brightness below which a texel of its texture is a line, and such texels show through the snow in the snow's shades (`relief_deep` in `world.gdshader`), broken in ragged gaps by a noise of deep snow, now and then a texel lower, in three tones from `RELIEF_DARK` to `RELIEF_LIGHT`, some greyer, some bluer (the user's pick 2026-12-16); shots `roof-snow`, `roads-snow`. A laid pattern (boards, a boardwalk, a log wall, wattle, roof tiles, cut stone, paving, brick, whitewash, blocks of metal: the material's `wear`, `wood`/`tile`/`stone`/`lime`/`metal`/`block` ([marks.md](marks.md)), kept in `Mat.shader_bits` from `WEAR_SHIFT`) keeps its tiles as drawn, so its courses run on unbroken, while the natural ground's tops are mirrored one of four ways a tile (`tile_mirror`); marks of wear lie over it instead, by the face's texel counted unwrapped (`wear_mark` in `world.gdshader`, the user's picks 2026-12-22: light and rare): a texel here and there a shade off, broad pale patches dithered at their edges (damp, faded, worn; lichen on tiles), chips under a joint, grain and now and then a knot in wood, moss in the joints of stone; now and then a cell's face has one pale crack of building decay's (`crack_mark` with one crack). A block cracked by building decay takes the same marks far more often (`age` 1; a block with no `wear` as stone). Snow on tops glitters a texel at a time in the sun's or the moon's light as the camera
  moves or turns, slowly when it stands (`world.gdshader` `snow_color`, `GLINT_SHARE` of the texels, `GLINT_STARS` of them small stars whose four neighbours glint at `GLINT_ARM`; `glint` passed from fragment to light with its colour in the twos, so none in shadow): in the sun's or the moon's light a glint takes a colour (`GLINT_ICE` mostly, `GLINT_GOLD`, `GLINT_LILAC`) as bright as the snow round it shows, at most `GLINT_TOP` past white (white on sunlit white snow would not show), brighter in a thin light (`GLINT`); in a torch's or a fire's light it is warm white (`GLINT_LAMP`). The pale blue specks of `snow_color` come and go the same way as the player walks (by `player_pos`) or the camera turns. In clear sun (`snow_sun`, Sky: daylight with no overcast) snow is lighter and softer: its tones closer together and less blue (`snow_color`), its hollows and slope steps shaded less, and light() lifts its shadows and the slopes turned from the sun part of the way to sunlit flat ground (`snow_lit`, `SNOW_BOUNCE`), tinted turquoise blue (`SNOW_BOUNCE_TINT`, and `snow_shade` for the dark texels of slope steps and drifts). Snowdrifts (`drifts.gd`: one mound, a ridge of two or a heap of three, leaning downwind, 0.9 to 6 units long, mostly small, big ones only where the ground round them is level, `_flat_radius`) get their normal set straight up in vertex(): the MultiMesh's flattening scale squashed it, so they took no snow and the light of a slope turned away; in clear sun their foot is shaded on the east and west sides only (`DRIFT_FOOT`) so a white mound still shows on white snow. Their relief: the cap baked lighter into the vertex alpha (`Drifts.RELIEF`); the facet's own slope (its normal from the position's derivatives) shades the side turned from the sun or the moon (`light_side`, `DRIFT_UNLIT`, the side toward it `DRIFT_LIT` lighter) and, in light(), the side turned from a torch or a fire (`drift_lean`, a varying from fragment to light; `DRIFT_LAMP_*`). WaterEffects: rings and splashes (fish jumping,
  a shot landing, wading, a fall into the water; `splash` kinds: `DROPS` a few drops at an oar's blade, `DEEP` higher and
  wider for a jump into deep water, `SIDE` drops thrown low to the sides on landing in shallow water or in a puddle
  after rain, `puddle_at` checking the puddle's noise and the roof map's `NO_PUDDLE` on the CPU as `world.gdshader` draws it;
  a pool of `RINGS` 10), the splashes of the fish (`fish_splashes.gd`, `FishSplashes`: a leap out of the water, the plunge back, something
  small going in, the small wake behind one right under the surface and behind a bird of the flocks that swims; of what the water's own are made of, the user's pick
  2026-12-22: drops of one pixel, broken rings, two arms of waves, in the colours of `splash` (`RING_FADE`, `DROP_FADE`), no
  outline, the rings and the waves with a darker trough beside them so they show on the white of a fall too; laid out
  beforehand, `assets/fish_splashes.png` from `tools/art/animals/splashes.py`, for each what lies on the water and what flies
  over it; one MultiMesh of `MOST` 64 with `particle.gdshader`, no shader of its own; all go on a picture together, `FLIES` 24 a
  second, so between two of them, and with none about, nothing is told to the screen; at most `MOST` − `KEPT` of them a wake's;
  shown as the rings are), the waves behind boats and rafts (`boat_wakes`: the ways of the bows of the `BOAT_WAKES` 2
  vessels going nearest the player, `water.gdshader` `boat_waves`: a short wedge from the bow, gone `WAKE_FAR` 4.8 units back, short
  feathers of crest a texel thick slanting inward along each arm (some left out, fainter inward, dithered away, never
  long bright lines: the user 2026-12-20), faint arcs across between the arms, churned water just behind; a bow that
  jumped more than `Boats.WAKE_JUMP` from its way's last point starts a new way; part
  «effects: waves behind boats»), fallen leaves floating on the water in autumn, in spring handfuls of the blossoming trees'
  petals under their crowns (`water_leaves.gd`: at most `MOST` 26 flat
  leaves in one MultiMesh drawn with `particle.gdshader` (no new shader code), filled from one buffer a frame; as many as
  the leaf fall gives (`share`, `Sky.leaf_amount`), gone when the water freezes; they come on fresh water open to the sky
  (`surface_y` -1) within the view, in still water only with a tree in leaf within `TREE_NEAR` columns, on a river
  anywhere; a river carries them by its current (`Currents`, the server's rule, asked at most `ASKS` columns a frame),
  in still water they turn in circles; a leaf stops at a bank; part «effects: leaves on water»), a spring's pool alive (`spring_effects.gd`, `SpringEffects`, part «effects: springs bubbling»: for the `SPRINGS` nearest springs within `NEAR` cells of the player, looked for every `LOOK` s by `LandLayout.spring_rises`, 2-px bubbles rising and bursting, a few star glints and a ring from its middle every `RING_GAP` s; none over a frozen pool), a handful of bubbles and a ring every few seconds over the nearest sunken boat within 28 cells (`wreck_bubbles.gd`, `WreckBubbles`, part «effects: bubbles over sunken boats»; [../camps.md](../camps.md)), steam over open water on cold mornings (one emitter of thin specks, `steam`) and, in a frost (`FROST_STEAM` −3° to `FROST_FULL` −20°, `DAY_SHARE` of it past the morning; `steam_strength`), wisps lying on the open water drifting downwind along the waves' way (`water.gdshader` `steam_wisps`, uniform `steam_haze`, none on the ice) and puffs rising off it in a few streams (`wisps`, from the first `WISP_SPOTS` spots within `WISP_BOX` of the view, the open holes in the ice first); while there is ice its polynyas and holes smoke too (spots looked for again every `ICE_LOOK` s; shots `steam-*`), fires and torches
  glittering on the water towards the viewer (`fire_glints`, looked at 5 times a second, every frame while a torch is carried; these trails and the sun's and the moon's run on
  over the surf, `light_trails`: on its sheet as on the water, up to the foam line, the crests catching them; on the film of water a wave leaves on the sand, `film`, they lie calm,
  a half-clear sheen with fine ripples a texel high (`film_light`), thinner as the sand dries), and the figures by the water mirrored in it
  (`sprite_mirror.gdshader`: the sprite upside down, drawn after the water and over the body's part under it
  (priority 2) with no depth test, kept to the water and the half of a shore's cell next to it (`SHORE_WET`) by the roof map's columns (by a lake or river flush with the land, the whole slope its water covers, `flush_shore`, only on a top the roof map marks `RoofMap.SLOPED`: a bank that keeps a sheer wall, or an islet, is dry ground level with that water; over a shore's slope going on down a level under the water, where its water lies over it, `deep_shore`, by the corners the roof map's a keeps there, `RoofMap.deep_code`), and off
  grass, low plants, boats (the rower's own reflection under the hull) and crowns by the stencil (`compare_greater 2`,
  as the x-ray; what else is low, a chest, is marked solid like the world since 2026-12-15); a figure is
  mirrored with open water within `MIRROR_LOOK` cells round its feet, a swimmer too. On the sand level with the sea (the sea within
  `SURF_LOOK` cells) and, after rain, on dry ground, it is mirrored at its feet instead: the shader shows it under the surf's sheet
  behind its foam (`SURF_SHEET`) and fainter on the wet sand a wave ran back from (`SURF_WET`), by the same waves as the water
  (`surf_wave`, `surf_left_foam` in `common.gdshaderinc`; nothing under the white water of a wave rolling in over the band the sea always covers, `surf_crest`) and the distance to the sea's columns (`sea_distance`, rings up to
  `SWASH_REACH + 1`), only when the water it is mirrored in is the sea's (uniform `sea`, `WorldCells.sea`: a lake or pond as high as the sea has no surf, so the sand by it mirrors nothing); and in the puddles world.gdshader draws (the same patches, open level ground; the roof map's g bit
  `RoofMap.NO_PUDDLE` marks tops that drain or slope). Its box fitted with `PixelView.sheared_box`; the water only tints its hue and the sky's light is taken to the power 1.6, so at night it is never brighter than the figure). The wind on the water
  (`water.gdshader` `wind_waves`; how rough: `wind_rough` in `common.gdshaderinc`, the global `wave_rough` from
  `Sky.wave_rough`, 0 calm .. 1 a gale): in a breeze patches of fine ripples sweep downwind; a stronger wind raises rows of waves
  across it, each crest cut into stretches holding a short bow of light (its middle ahead of its ends) with a darker trough
  behind, more bows the stronger it blows (longer and faster waves on the sea than on a lake, fainter over the shallows and on
  murky water, none under ice, and the calm water's drifting ripple lines pale); whitecaps from rough 0.42 on the sea (0.62
  on a lake): a few stretches of a crest (`CAP_RUN` texels each) hold a white bow two or three cells long, three texels thick in
  its middle, each breaking on a clock of its own and fizzing away; from 0.85 short faint dashes of foam run along the wind.
  Nothing of it goes out at once (the user 2026-12-23): the water's roughness follows the gusts (`Sky.update_waves`, `WAVE_WIND`), up over
  some `WAVE_RISE` 2 s, down over some `WAVE_FALL` 8 s, so the waves outlast the gust that raised them; a bow grows from its middle
  and brightens and goes down the same way back, each in its turn (`BOW_SOFT`) and slowly by itself while the wind holds
  (`BOW_SWELL`, `BOW_PACE`); a whitecap breaks fast and is gone in `CAP_LIFE` 4 s, a new chance for the next one there, fewer
  the calmer (`CAP_SOFT`); the ripples' patches have soft edges. What draws a new thing of the wind on the water makes it a share
  of 0..1, never a `step` of the roughness. `Sky.settle` (the photo mode's sky) takes the wind's roughness at once.
  The crests run one of 8 fixed ways (`waves` uniform from `WaterEffects._waves`: the nearest way to
  `Sky.wind_now` once it is `WAVE_OFF` off, turned to over `WAVE_TURN` s, dithered texel by texel; a wind weaker than `WAVE_LULL`
  turns none: between the gusts of a calm it blows the other way for a moment), so they never swing round
  the world's origin as the wind turns. The same roughness widens the shore's foam by up to two texels. All the water's foam (shores of the sea, rivers and lakes, swamps, waterfalls) dulls as the clear sun goes
  (`snow_sun`), to `FOAM_DULL` 0.72 of its colour under clouds, in rain, at dusk and at night, so it no longer glows over the dimmed ground. The surf follows the weather's
  wind rather than its gusts (global `surf_sea` from `Sky.update_surf`: how rough the sea is, 0 calm .. 1 at `SEA_STORM_WIND`,
  settling over some `SEA_SETTLE` 20 s, snapped at once by `tools/shot.gd`, and the waves' clock): the rougher the sea, the oftener its waves come (`SURF_PERIOD`
  7.5 s calm, `SURF_PERIOD_STORM` 4.5 s, so the closer together), the bigger, the farther out they break, the wider their white
  water and foam line, and the farther up the sand they run (`surf_size`; the sheet's length `SWASH_REACH` stays the limit; see
  `docs/systems/chunks/streamer-mesher.md`). Hidden with the part «effects: waves on water» and on `water_fx` 0 (the surf still
  follows the wind). NatureEffects: dandelion fluff,
  midges by the water at sunset and over one standing still (faint single pixels pulled back to a slowly wandering middle, `_midge_drift`, so they dart to and fro across it), dragonflies over the water, dust or snow from
  under the feet. `src/client/view/effects/tumbleweeds.gd` (held and stepped by NatureEffects, `tumbleweeds`) — tumbleweeds:
  in a biome with `tumbleweeds` (desert 3, rocky desert and salt flat 2, red rocks 1) up to that many balls of twigs
  (a 14 px sprite of 8 turns drawn in code, `sheet()`, lit and casting its shadow by `sprite.gdshader`) come in
  from upwind past the screen's edge and roll with the wind (`Sky.wind_now`: `PACE` + `PACE_PER_WIND` × its
  strength), turning as they roll, hopping now and then and up a rise of a cell, resting against a higher one up to
  `STUCK_MOST` s, gone past the screen, off the kept chunks or over water. A picture of the client only, each player
  sees their own; the part `effects: tumbleweeds`; the shot `tumbleweeds` (`scatter`).
  `src/client/view/effects/blown_snow.gd` (held and stepped by NatureEffects, `blown`) — the ground blizzard: trickles of snow
  the wind drives along the ground (`Clock.blown_snow`, [time-weather.md](../time-weather.md)), round the snowdrifts
  (`Drifts.shared_band`, a band a frame), curling in their lee and at the foot of walls, ending at open water. A
  trickle's way (`Way`) is worked out once, `POINTS_A_FRAME` points a frame, some of the ways are run again (`AGAIN`),
  and laid as a ribbon into its own place of one mesh of `MOST` ribbons: one draw, and only the regions of a new ribbon
  go to the graphics card. `shaders/blown_snow.gdshader` runs the snow along it. Not under a roof, nothing on
  «effects» off; the part `effects: ground blizzard`; `held` blows it at its fullest (the benchmark's novelty, case key `blown`).
- `src/client/view/effects/fight_fx.gd` (`game.fight_fx`, a Node2D in the 3D view's own viewport, stepped by `main.gd` just before the
  camera; decision 349, the user's picks 2026-12-27) — how a fight and a hunt feel; it only looks, the server has decided the blow. The
  setting «Fight effects» (`fight_fx`: off, soft, bright; soft as the game comes) picks a row of `LOOKS`; `set_strength` off leaves nothing
  of it on the screen (`_stop`).
  - One's own blow or shot comes by `struck` (from `Controls._did`, with the seconds till it lands): the trail of a blade's strong blow
    (`WorldActions.STRONG_FROM`), along the way the figure swings it (`TRAILS`: an arc by swing and direction in the figure's own pixels,
    behind the body where it faces away; the user's picks 2026-12-27). A tool's swing leaves one by itself about once in `TOOL_TRAIL`
    (`_watch_swing`), a scythe's too, none with the effects off. As the blow lands
    (`_land`, `MEETS` later, when the figure's frame shows it) the jolt (`CameraRig.push`; none with «Screen shake» off), the standstill of both
    (`Player.hold_work`, `Creatures.hold`; only their pictures), a star, sparks and the ground's dust.
  - `trail(node, to, what)`: the streak behind a shot in flight, one's own or another player's (`Others`), a mesh in the world, so trees hide it, and dust where it misses; a shot that burns has its own tail (`burning_shots.gd`) and no streak.
  - A shot that kills past `FAR_SHARE` of the weapon's range is followed by the camera (`chase`, `CameraRig.follow`), never with a beast after the
    player or in a duel. A touch, a key, a beast or the player walking off brings it back (`let_go`); meanwhile a tap on the world does
    nothing else (`away`, `Controls`).
  - A weapon drawn (`WeaponAim.share`) brings the view nearer and toward the aim (`CameraRig.zoom`, `aside`); a beast in `warn`, `charge` or `bite`
    within `WARY_REACH` and after this player (`after_me`, not a cat at its mouse) makes it back off.
  - The last blow (`last_blow`: a beast of `BIG` kg or more, a far kill, the end of a duel by `duel_over`) comes near, and is slow
    (`Engine.time_scale`) only alone in one's own world.
  - `CameraRig.set_zoom` scales the picture drawn, so coming nearer costs nothing; under 1 the image is made larger once, as it begins, by what
    the strength needs. `hold` is the benchmark's (case key `fight`).
  - A blow taken (`hurt_fx.gd`, `FightFx.hurts`; the user's picks 2027-01-02) comes by the event `HURT`: the one struck flinches and flashes red
    (`Player.take_blow`, by `src/client/common/flinch.gd`, which beasts share), `body_hit` sounds, lower the harder the blow; these two stay with
    the effects off. For the player's own, `BodyFeedback.struck` reddens the side it came from, the wider the harder (`SIDE_LOOKS`, from `LIGHT`
    to `HEAVY` points), and lays a mark there for about a second (`src/client/ui/hud/blow_marks.gd`: claws of a `sweep`, a dent of a `rush` or a
    blunt thing, teeth, the cut of a blade; large and see-through, no blood). From `DAZES` on it also dulls nature and the music (`Volumes.daze`).
  - The blow that kills (one's own at a beast or a player, the last of a duel, or one the player dies of; the user's ask 2027-01-02) stops all for
    `LOOKS.freeze` s as it meets the body (`freeze`): the 3D view keeps that frame (`still`, `MainFrame._draw_view`), so it is the same with others
    in the world, and alone the world waits too (`Engine.time_scale` at `FREEZE_PACE`). The one struck is white all over meanwhile and `Flinch.WHITE_TIME`
    after (`PixelView.FLASH_WHITE`, `Creatures.finish`, `Player.whiten`), then reddens and falls. Another player killed stands till the blow lands
    (`Others.felled`). Killed by somebody else, they are white without the standstill. Not with the effects off.
  - A blow held on for shoves the beast's picture up to `Flinch.SHOVE` pixels (less the heavier it is, `Creatures.SHOVED_KG`), raises dust and
    takes more tufts off it. `voice` names the sound of a blow by the weapon and what it met (`hit_blade`, `hit_blunt`, `hit_fist`, `hit_shell`).
- `src/client/view/effects/near_air.gd` (held by `Effects.near`, a Node2D in the 3D view's own viewport, stepped by `Sky`; the user's
  pick 2026-12-26, decision 323) — what the wind carries right before the lens, out of focus: a leaf in autumn wind or a summer
  gale (in the colours of the crowns round the view, `Effects.torn`; none in a land without trees) or a petal while trees are in
  blossom, a few together at different depths (`DEEP`: the farther from the lens the smaller, the sharper and the slower) in `GAP`
  10–20 s; from the wind `STORM` on gusts of them, and of snowflakes in a blizzard, every `GUST_GAP`, and clouds of sand with grains in a sand storm. Leaves, petals and flakes keep off the middle of the picture
  (`CLEAR`), and all pass by faster than the ground when the camera moves (`NEAR_PACE`). Only a picture: nothing goes over the
  net. Drawn as canvas pictures blurred beforehand (`_paint`, `ROWS` rows a frame), at most `MOST` 24, with no shader of its own;
  drawn in the 3D viewport, the grade and the screen effects take it as the land. None in the perspective views nor under a
  roof; the setting «Жизнь в воздухе»; the part «effects: things before the lens».
- `src/client/view/effects/rain_wall.gd` (held by `Effects.wall`, a Node2D in the 3D view's viewport, stepped by `Sky`) — the front of a
  downpour ([time-weather.md](../time-weather.md)) crossing the view: one rectangle of `shaders/rain_wall.gdshader`, which works
  out from two linear functions of the pixel how far from the line the ground under it lies, and draws the see-through shafts
  of rain behind the line, the shade of the cloud and the first drops before it, and the wet ground till the ground's own wet
  has come (`damp`; the ground's shader is not touched). The rain's particles and the splashes are hidden before the line
  (`rain_front` of `particle.gdshader`), and right behind it the splashes come four times as often, with a crown on any ground.
  Drawn only while a front crosses the view and for `FADES` s after; none under a roof or in the perspective views; the part
  «effects: front of a downpour»; `held` crosses it again and again for the benchmark (case key `wall`).
- `src/client/view/effects/steam.gd` + `shaders/steam.gdshader` (held by `Effects.land_steam`, stepped by `Sky`; the user's look: as over a cup of
  coffee) — steam after a summer rain ([time-weather.md](../time-weather.md)): veils thick at the foot and clear at the top that
  sway and swell. They stand on the far edges of roofs (their near ones too), of steps of the land and of paths, a quad a cell's
  side, and here and there by themselves on open ground (`OPEN`), one MultiMesh of at most `MOST`. The height and the sway go by the
  place along the picture, so neighbouring quads make one veil; all the movement is the shader's. The edges are looked for
  `BUDGET_US` a frame and kept by the chunk till its cells or the camera's turn change. The search begins while it still rains, so the steam
  grows out of the ground as a whole in `COMES` s; when the camera turns it goes and comes again on that side's edges. The part «effects: steam after rain»;
  `held` for the benchmark (case key `land_steam`).
- `src/client/view/effects/hot_springs.gd` (`Effects.hot_springs`) — the steam over hot springs ([time-weather.md](../time-weather.md)): veils of
  `steam.gdshader` on some of the water's columns (by a hash), up to `MOST` in one MultiMesh, tinted by the daylight. The chunks round the
  view are looked over a few at a time and kept till their water changes; it also gives the warm water's places for the thawed ground
  (`fx.warm_water`). The part «effects: steam over hot springs»; `held` stands `HELD` veils round the player for the benchmark (case key `spring_steam`).
- `src/client/view/effects/heat_flashes.gd` (`Sky.heat`) — heat lightning before a thunderstorm ([time-weather.md](../time-weather.md)):
  flashes of 2 to `FLICKERS` flickers, a pause of `REST` seconds between them, shorter and the flashes brighter as the storm nears.
  `grade.gdshader` `far_flash` (the way on the screen to the storm, the place along that edge, how bright) lights the land from
  beyond the edge in dithered steps; fainter by day (`BY_DAY`), none under a roof, in the perspective views or in a land of sand
  storms. `held` keeps a flash for the benchmark (case key `heat`).
- `src/client/view/effects/snowfall.gd` + `shaders/snowfall.gdshader` (held and stepped by `Effects`, `snowfall`; the user's picks
  2026-12-26) — the falling snow in depth: small sharp flakes round the player that sway down, settle on what stands there
  (`roof_level`) and lie a moment, and `NEAR` big snowflakes before the lens, the nearer the bigger, the softer and the faster
  (pictures `assets/snowflakes.png`, drawn by `tools/art/snowflakes/`). One MultiMesh whose shader works each flake out from the
  snow's clocks and the way the wind has carried it, held to the world by its place and its height; the CPU sets some uniforms a frame. The box they fill (`box_of`) covers the
  view at the camera's nearest step, so the flakes drawn go with the picture's size (`THICK`, at most `MOST`); their share and pace
  with `Clock.snowing` (`look_of`: a light snow, a snowfall). `light_up` gives the sky's light and the nearest fires, lamps and
  torch, which warm the flakes at night. Drawn after the trees (`render_priority` 1), which are transparent things too. `held` is
  the benchmark's (case key `snow_deep`).
- `src/client/view/effects/near_fall.gd` + `shaders/near_fall.gdshader` (held and stepped by `Effects`, `near_falls`, `_fall_near`; the
  user's pick 2026-12-26) — the rain, the hail, the sand and the ash between the player and the viewer, in depth as the snow: the
  nearer the bigger, the softer and the faster. One MultiMesh a kind (`KINDS`: how many, how big, how fast, the colours) over the
  small sharp ones round the player that the emitters keep; the shader works each out from how far they have come (`gone`) along
  the way those round the player go over the picture, and gives it another place each time it comes anew. Big ones keep off the player. Hail and
  ash are drawn by `assets/near_fall.png` (`tools/art/near_fall/`), a streak of rain and a grain of sand by the shader. The rain
  has none before a downpour's front (`rain_front`). None under a roof nor in the perspective views. The setting «Precipitation in depth» (`deep_fall`, on by
  default, in no preset; `Effects.set_deep`) leaves out these, the snow's near flakes, a storm's snow and sand before the lens
  (`NearAir.deep`) and the grade's near streaks (`storm_near`). `held` is the benchmark's (case key `fall_deep`).
- A storm's blur (`Sky.storm_blur` → `CameraRig.blur_by_storm` → `storm_blur` of `grade.gdshader`; the user's pick 2026-12-26):
  in hail, a downpour, a thunderstorm, a blizzard and a sand storm (the wind from `STORM_BLUR`) the picture blurs towards its
  edges, as wide as by a puffball's spores but with no swimming, the middle with the player sharp; in full in a gust, `LULL_BLUR`
  between two. It lies under the haze, the colours and the drops on the glass. It would wash out the rain's streaks, a pixel wide, so the grade
  draws them anew over it, the near big ones too (`rain_near`; `storm_rain`, `Sky._rain_over_blur`, `shaders/rain_streaks.gdshaderinc`). None under a roof, in a ground blizzard (a weather's `clear_air`), in the big pixels of a palette
  or without «Жизнь в воздухе». While it lasts the grade is drawn on the screen's own pixels (`_place_grade`).
- `src/client/view/effects/whirl_air.gd` (`Effects.whirls`) — whirls of wind: dust devils and whirls of autumn leaves, where
  `Whirls` of the shared rules says one is now ([time-weather.md](../time-weather.md)), so all players see the same ones.
  Its pool of `DustDevil` (`src/client/view/effects/dust_devil.gd`, two of dust and two of leaves, one MultiMesh each) is made at
  the start, so the shaders' warm-up finds them; all the motion is in `shaders/whirl.gdshader`: the ground's dust is
  stirred first, then the column rises (`grown`), and at its end it widens and thins from the ground up (`gone`). The
  colour is the ground's under it. `hold_whirls` holds them round a place for the benchmark (case key `whirls`).
- `src/client/view/effects/fall_bow.gd` (`Effects.fall_bow`) — the small rainbow in a waterfall's spray, when `SprayBow` of the
  shared rules lets it be ([time-weather.md](../time-weather.md)): one upright quad (`shaders/fall_bow.gdshader`), six bands
  broken by drifting mist. It stands at the foot of the nearest fall on the player's side away from the sun and glides
  along it as the player walks; the falls round are looked for a few rows of cells a frame. `hold_fall_bow` holds it for
  the benchmark (case key `fall_bow`).
- `src/client/view/effects/wisps.gd` (held by `Effects.wisps`, moved by `Sky`) — will-o'-the-wisps: on nights out of winter up
  to `WISPS` pale flickering emitters wander over the murky water of swamps and bogs (`WorldCells.murk`) near
  the view; one the player comes within `SHY` of slips away fading. `Effects.puff` — the spores of a picked
  or crushed puffball (a plant's `puff`; `WorldActions.spores`, the event `spores` from a server), at once.
- Wind over the grass (`grass.gdshader`, `wind_wave`): gusts roll over the plants in patches along the global `wind` at
  `GUST_SPEED` units a second, cut out of the clouds' noise: large patches (`GUST_SIZE`) with smaller ones going slower
  at their edges (`GUST_RAGS`), so they differ in size and strength, come at odd times and leave calm between them (the
  user 2026-12-26; even waves showed as stripes on a garden's beds). Under a
  gust the tips lean downwind by `GUST_BEND` + `GUST_WIND` × the wind's length pixels (at most `GUST_MAX`, × 1.7 for tall
  grass) and are up to `GUST_LIGHT` lighter toward the tip, so a meadow or a field of ears shows the gusts from afar.
  Each blade also flutters a little on its own clock. The gusts run one of 8 fixed ways, crossfaded near halfway
  between two (as the water's waves, never a continuous angle). Shots `wind-grass-meadow`, `wind-grass-ears`,
  `wind-grass-storm`.
- Curious plants (`grass.gdshader`): a custom plant with `looks` brings its other look as the second half of its
  frames (`sun`: the sunflowers, whose heads turn after the sun: all its frames `Plants.SUN_VIEWS` times over, from sixteen
  ways round); `PixelTextures.build_plants` lays the plants in rows of `PLANT_ROW` (256, 2048 px: in one row they had come to
  the 4096 px a phone's texture may be wide; `plant_at`, `plant_cut`, the shader's own `plant_at`), and writes a row of texels under each
  (`looks_texel`: red shy, a quarter of it sun, green night, blue
  the shift, alpha 1 for `after_rain`, 0.25 for `autumn`, 16/255 for `phenomenon`, 0 for the others) and the vertex shader swaps the column — shy while the player stands within `SHY_REACH`, night
  past a `night_glow` of its own; sun by the way the heads look now, the global `sun_heads` (`Sky.heads_way`: from the east at sunrise over the south to the west at sunset, back through the night), as the camera sees it at its turn, the plants of a field a little apart; an `after_rain` plant (a puffball) grows in four steps by the global `shrooms` (`Clock.shrooms`, set by `Sky`), its column sooner or later by the same sum as `Clock.shroom_size`; an `autumn` one (honey fungus, porcini) so by the global `autumn_shrooms` (`Clock.autumn_wave`), one of a rare phenomenon by `phenomenon_bloom` (`Calendar.bloom`), its column's turn an integer hash (`bloom_place`, as `Clock.bloom_place`: the even sum stands in slanting rows where every column has a flower). Texels of a custom picture with an alpha of 200..240 glint by day (dew).
  The second texel of each custom column in that row (`sway_texel`) is the plant's `sway` (0..2 as red × 2): the tips of every custom plant, crop and sapling sway in the wind like a grass tuft's times it (0 for a cactus or a puffball); moss and mushrooms of the engine stay still.
  Trodden grass (`trodden()`, the map `trample_map` of `src/client/world/trample.gd`, stamped by every stride that leaves a print): a plant that sways (tip above 0) lies over up to 5 pixels the way it was pushed (forward in the middle of a path, aside at its edge), up to 64% lower in steps, sways less, lies flat for `TRAMPLE_HOLD` and stands up again by `TRAMPLE_LIFE`; the shot `trample` (`tread` legs) shows it. A plant lying on the water (lilies) is moved whole by the same map, `PART_TEXELS` at full strength, where a swimmer or a boat parted it (`Trample.part`): it glides out over `PART_IN`, stays `TRAMPLE_HOLD` and glides back by `TRAMPLE_LIFE` (smoothsteps, no jump; the clock `trample_now` counts `TRAMPLE_TICKS` a second).
  The surf and a trail along the way a swimmer swam, fading as it ages (`wake_trail`, `wake_now`, from `WaterEffects`; the glow makes the water opaque so the open sea shines as bright as the surf) glow blue on rare warm nights in
  bays of plankton (`sea_glow`, set by `Sky` from the night, one in `SEA_GLOW_NIGHTS` (`Sky.glowing_night`), and
  the season, `water.gdshader`). The plankton glows only in the sea, not in lakes, ponds or rivers: the sea's water cells carry `WorldData.SEA_WATER` from the generator (the layout's `OCEAN`), the mesher gives them vertex alpha `SEA_ALPHA` (plain rows: `SEA_TILE` over the depth in the key), and the shader's `sea_here` lets it glow only there.
- `src/client/view/light/glow_lights.gd` (held by `Effects.glows`) — small teal pools of light round the glowing
  mushrooms at night: `Foliage` notes where each glowing mushroom stands (`Job.glows`, kept through a patch),
  `ChunkStreamer` hands them over per chunk (a chunk's new spots are picked within `PICK_SOON`, not in the frame it
  comes, and a chunk gone takes its lights at once: streaming into a cave picked every frame, WA-034), and every `PICK_EVERY` s the `LIGHTS` (4) groups nearest the
  view get a short light (`REACH` 1.6 units, one per group `APART`; each group its own pale brightness within `ENERGY`, 2–4 times dimmer than at first); the others glow only on their own
  (`grass.gdshader`). Off by day and under snow, like the caps, except below the sea's surface (`sea_top`, set
  by `ChunkStreamer._apply_plants`), where they fade in over 4 levels by day too, as `dark_glow` does. A second
  set, `Effects.lit` (`lit` true), lights the cells that cast light (materials with `light`: lava, crystals)
  always, each light in its material's colour (`Mat.lights`), `LIT_REACH` 3.2, `LIT_ENERGY`, `LIT_APART`: the
  mesher notes such cells that show to the air (`ChunkMesher.Job.glows`/`glow_mats`, kept through a patch) and
  `ChunkStreamer._apply_lit` hands them over. These lamps light people, animals, things and snowdrifts alone, not the
  ground (`light_cull_mask` without `LAYER_GROUND`, with `LAYER_DRIFTS`): the light there is `GlowSkin`'s. Both sets give way to the fires: Android's renderer lights a mesh
  by `PixelView.MOBILE_LIGHTS` (8) point lights at most, so each frame `Effects` lets them have only what the
  fires and lights set down near the view (within `WARM_NEAR`) and the player's light leave (`Effects.warm_lights`,
  `most`; the cells that cast light first, then a crater's fires, then the mushrooms); lights of no energy (the player's light by day, the lightning's between flashes) are
  hidden, as they take a place too.
- `src/client/view/light/glow_skin.gd` (held by `Effects.skin`, `shaders/glow_skin.gdshader`) — the light that all the cells
  which cast light (lava, crystals) throw on the ground, the walls and the grass, however many there are, without a lamp
  (decision 328, item 4; before, only the four spots nearest the view lit the ground). Over a chunk with such cells near, the faces of
  its ground that the light comes to are drawn once more, adding the light: each corner carries it in the vertex colour (1 is
  `FULL` = `GLOW_FULL`), the shader looks up the ground's own texel, moss and snow, and fades it in dithered steps.
  `world.gdshader` is untouched (it has no registers to spare on a phone). The light spreads through open cells
  (`Lay._spread`), each lit by the source that lights it best, so none comes through a wall; a crystal reaches `REACH` 6 cells at `BRIGHT` 0.88,
  a molten material `REACH_MOLTEN` 9 at `BRIGHT_MOLTEN` 2.04 (the user's pick, 2026-12-26); under the open sky by day `BY_DAY` (half) of it is
  left (the global `glow_open`, 0 with none near). The plants look up their column in the picture `glow_map` (256 columns
  round, the level in alpha; `grass.gdshader`). A chunk is worked out from its kept mesh buffers
  (`ChunkStreamer.ground_of`, `ground_kept`; `KEEP_CHUNKS` round the player), `BUDGET_US` a frame, the nearest to the view first, 5–12 ms a chunk on a
  desktop; anew when its ground is built, its light changes or a cell changes within 9 cells (`on_cell_changed`).
- `src/client/view/effects/lava_vents.gd` (held by `Effects.vents`, made with the effects' `_emitter`) — sparks and black
  smoke over a crater's lava: `Effects.set_lights` hands it the same cells as `lit`; the molten ones (a material
  with `molten`, `Mat.MOLTEN`) of a chunk showing at least `VENT_MIN` are a pool, pools within `CRATER` (24 units)
  of each other one crater, its vent the molten cell nearest their middle; every `PICK_EVERY` s (gathered again only
  when the pools change or the view moves 4 units) the `VENTS` (2) craters nearest the view and open to the sky (a
  lava cave gives none) throw up sparks (3 px, falling back yellow to red) and a wide plume of round black puffs
  (`_puff`, `PUFF` px, emitted over a sphere of 1.4 units), and their middles go to the world shader's globals
  `lava_flow_a`/`_b`. `world.gdshader` draws a molten top or wall by `molten_color` instead of its texture: plates
  of crust with glowing cracks and melt in four tones from two `cloud_noise` fields, carried out from the nearest
  crater's middle (within `LAVA_REACH`; else drifting) in two crossfaded phases of `LAVA_PHASE` s (a flow map, so the
  pattern never stretches), hotter and crustless at the middle, rings of waves running outward, bubbles bursting;
  down a wall it runs down. No snow or hoarfrost lies on a material that glows, nor `RoofMap.HOT_REACH` (3) cells
  round one with a dithered edge: the biome map's b (`RoofMap._fill_biomes`: a chamfer distance over the chunk and
  a margin from the chunks beside, `hot_cols`), looked up only where snow or hoarfrost could lie.
- `src/client/view/effects/crater_fires.gd` (held by `Effects.crater_fires`) — blue fires of burning sulphur round a crater by
  night, as on Ijen in Java (decision 239): round the craters `lava_vents.gd` shows (`places`, and `rims`: how far
  their molten rock reaches), in a ring `RING` cells wide on ground whose material has a `rim_flame` (basalt, ash: the
  colour), open to the sky with nothing on it. A square of `GRID` cells has one fire at most, on `SHARE` of the squares,
  its place by the square's hash: the same every night and for everyone. The ground is looked over `SQUARES` squares a
  frame, all of it anew every `LOOK_EVERY` s. At most `MOST` (28) burn, all the points of one emitter (a flame 5–8
  points, `SPECKS`; moved `STEPS` (30) times a second, else they cost twice what the rain does), with a `GlowLights` set of their own, faint (`LIGHT_ENERGY`), as the few lights move from fire to
  fire with the view. `Effects.hold_crater` holds one on any ground for the benchmark.
- `src/client/view/effects/burning_shots.gd` (held by `Effects.burning_shots`) — the fire of a shot that burns (an item's `shot.burning`,
  a fire arrow): a flame on the head of the arrow drawn (`Effects.nock_shot`, `Player.shot_head`; a figure's key each, the
  others' too), one flying with it with a tail and sparks (`fly_burning` from `Props.fly_shot`), one burning down where it
  fell, but in water. A light of its own for the newest `LIGHTS` (3), without shadows. `Effects.hold_burning` holds them
  for the benchmark.
- `src/client/view/effects/meteor_view.gd` (held by `Effects.meteor`, moved by `Effects.step_meteor` before the sky's light is worked
  out) — a stone falls from the sky ([phenomena.md](../phenomena.md) «A stone from the sky»). Three quads of one shader
  (`shaders/meteor.gdshader`, `blast` 0 the flight, 1 the blow, 2 the hot stone's smoke) laid in the plane of the picture, in whole
  pixels of it (`PixelView.snap`), every tone flat and every speck a square. `Sky.bolide` [the way to it, its colour, how bright]
  takes the one light that casts over from the moon while it outshines it, by how the eye sees both (`BOLIDE_BLEND`), and turns the
  night's colours part of the way into the day's; `Sky.blow` is a gust on top of the wind that dies down by itself. The hot stone's
  own light counts among those a phone's object may have (`MeteorView.shines` in `Effects`' share of `MOBILE_LIGHTS`). The cells that
  glow are found as `GlowLights` finds its own (`set_spots`). `Effects.hold_meteor` has one come down again and again for the benchmark.
- `src/client/view/light/window_glow.gd` (held by `Effects.windows`) — windows lit from inside: `Props` hands over each
  window placed (an item with `window`) with its voxel model; every `PICK_EVERY` s the lit fires and lights set
  down under a roof (`Effects.roofed`) within their reach of a window (and `HEIGHT` up or down) give it a target
  glow, more the darker the sky (`DUSK`..`NIGHT` of `Sky.sky_light`), and the glow eases to it. A glowing window
  gets a child mesh of its glass alone (voxels bluer than the frame, `GLASS_BLUE`) with its own copy of the
  material (`window_glow.gdshader`, warm colour mixed over the glass, flickering with fires): only the faces
  looking away from the lights glow, so it shows from outside. A window that does not glow draws nothing; the
  base material is drawn ahead in `ShaderWarmup`.
