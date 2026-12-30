# The player's sprite

Part of [The character: bag, strengths, skills, body, death, sprite](../character.md). The sheet of the player's frames from PNG layers.

- `src/client/view/figures/figure.gd` — the sheet of the player's frames from `content/core/sprites/` by `player.yaml`
  (layers, the marks of the hands `hands.png`, a sheet for each tool in the hand or the item's icon), built by
  a part of a row per frame (`Figure.only`: just that many columns from `first` on, the standing frames the bag's
  figure shows, `FigurePreview`, or those of a throw; the world's player steps its sheet in `Player.build_step`,
  which Main's frame calls before the camera places the figure, so the frames after a change of what is held show it
  as the game's code part «figure»). A layer's picture is read in a step of its own, by the first sheet that takes it,
  and kept as cells of ten frames, squeezed (`Figure._cell`: 15 KB, where the picture whole takes 3 MB and a figure has
  nine), only the part drawn in, and the outline goes round that part alone. The sheet's last columns are made only when wanted
  (`_columns_wanted`): the dances' for one dancing, an instrument's frames (`play_*`) with one in the hand, the falls for one dead; a frame a sheet has not
  shows the standing one (`SpriteSheet.frame_at`), so new rare frames go to the end; `hands.gd` — what in the hands is seen on the sprite; `sprite_sheet.gd` — the sheet of frames by data.
- **The body** (the user's reference and picks of 2026-12-27; it took the place of the chibi of stage 3): 13×16 px with its
  outline in the 32×32 frame. A head nine wide with ears and the old eyes, no neck, a trunk of four rows, feet a row high,
  two hands like cubes of 2×2. **Of an arm only the hand is ever drawn** (the user's rule). `tools/art/player/player_art.gd`
  (`PlayerArt`) puts each frame together of those parts: `HEAD`, `TRUNK`, `_feet`, `_block`; no frame is drawn by itself.
  The outline round everything is the game's own (`SpriteSheet.outline_rect`, `player.yaml` `outline`, a dark brown), under
  the feet too; where a hand meets the body, and where a thing held crosses it from row `seam_from` down (`Figure._seam`,
  under the face), the line is a lighter brown (`seam`). The body is an odd number of pixels wide in an even frame: its
  middle is a pixel left of the frame's in every direction.
- **The poses** (`tools/art/player/player_moves_art.gd`, `PlayerMoves`): a frame is a few words, where the two hands are, whether
  each is before or behind the body, how the head nods and the body leans, which way the thing held points. A thing is one
  picture turned round the hand (`ToolArt.turned`), so a new one needs no movement of its own, only its shape in
  `ToolArt.SHAPES` and the work it plays (`anim`, `player.yaml` `works`):
  - tools and blades strike by two blows, `chop` (over the head down) and `slash` (round the body from the side). Each blow
    takes one of them at random (`player.yaml` `swings`, `Player._swing_for`), an axe and a sword alike; a blade held up for
    a strong blow plays the one it is raised for (`Player._raised`). Both strike on the fourth of six frames, half the
    swing, as every work does (`Controls`);
  - `dig` a shovel; `reach` bare hands and all without a work of its own; `thrust` a leister in both hands; `aim` a bow, drawn
    as each frame bends it (`bow` of the frame); `eat` food, up to the mouth, the head nodding onto it with the eyes shut;
    `rod` a rod held out over the water while it fishes;
  - `mow` a scythe, held level in both hands and swept past the feet from one side to the other. It is long for the frame,
    so `ToolArt.mown` lifts its far end and it is carried turned inwards from behind (`inwards`): **a scythe is whole in every
    frame**, mowing and carried (the user's word; `ToolArt.sheet` complains of a pixel cut as it is drawn, `view_sprites_test`
    looks at every scythe on every build);
  - `guard`, `guard_walk`: a shield held up before the body, standing and walking, the other hand drawn back. A shield's sheet
    (`tools/art/things/shield_art.gd`) has two columns, hung at the side and raised, and is laid over the fists
    (`Figure.shields_of`, `guard_columns`); the body faces `Player.guard_way`, the one who attacks;
  - the hand that waves, points or beckons is free of what it holds meanwhile (`free`); clapping, paddling and playing both
    are (`bare`).
- **The trail of a swing** is not in the sheet: `FightFx` draws it over the world along the way the thing is swung (`TRAILS`
  by swing and direction). A blade leaves one by a strong blow only, a tool and a scythe about once in `TOOL_TRAIL` swings
  ([camera-effects.md](../rendering/camera-effects.md)).
- The walk and the swim play as fast as the body really goes: the ground covered each frame, the player's and the others',
  eased over `GAIT_EASE` and kept between `GAIT_LEAST` and `GAIT_MOST` (`player.gd` `gait`). Asleep the frame drawn standing
  with the eyes shut is laid on its side (`Figure._lay_down`).
- One who sits on the ground (`sit`: the gesture, a seat, a raft) is `PlayerArt.SEAT` two pixels lower than one who stands,
  on the same line, the legs out in front: the feet apart from the front, a foot forward from the side, none from behind. A
  boat's rower (`row`) sits on a bench as high as one stands, the hands on the oars; one who only sits there is drawn as
  high (`Player.BENCH_UP`). Rowing goes in time with the oars (`Boats.stroke` of `row_phase`). A raft's one oar (`oars` 1)
  is paddled on the right side, then on the left (`paddle`, `Boats.paddle_stroke`); it is drawn in layers of its own, `oar`
  over the body under the fists and `oar_back` behind it, and so are the instruments played (`play_*`, the hands `bare`;
  shown as a gesture while the music goes on, `Gestures.of`, `Music`).
- The dances (`dance_*`, `PlayerMoves._dance`, columns 81-92): eight half beats each of a few poses (a squat folds the trunk's rows,
  `fold`; a jump lifts the whole body, `hop`; `feet` set anywhere); `turns` in `player.yaml` turns the body an eighth more with each
  frame (`Player.facing_on_screen`). Their columns are built only while the figure dances (`Figure.dances`, a few frames, it stands
  meanwhile). The sheet is 119 columns, 3808 px; past 128 it would be wider than the 4096 px some phones hold.
- A thing thrown out of the bag, the work `throw` (`Player.throw`; a bottle into the sea,
  `Props.cast`), is swung by the slash's frames (the work names the same columns), in the hand in use in place of
  what that hand holds, which is put away meanwhile: a sheet of just those columns (`Figure.first`, `only`) is built in
  some five frames, the body standing turned to the throw, and shown while the work
  plays (`Player.sheet`; `Player.whole` stays that of the look and the hands, for whatever wants another frame of
  the figure). From the strike on (`Player.LOOSE`) the hand is empty (`until` of the thing) and the thing flies, beside the body as
  high as the hand was (`Player._loose`), so never across the face; a swing cut short lets it go at once. A bottle
  floats on where it came down, in each game that saw it thrown (`src/client/game/sea_bottles.gd`, owned by `Props`): it
  plunges, comes up with its neck out of the water and rocks there, rings round it, drifting out from the shore and
  round what stands in its way, till it is off the screen or, `SeaBottles.AFLOAT` s later, goes under; a picture only,
  nobody takes it out (the server's bottle sails, [time-weather.md](../time-weather.md)). A picture
  of the figure elsewhere (the reflection in the water, a wall mirror) takes the texture with the frame, or it shows
  stripes of the wrong sheet. An arrow leaves the bow half the swing after the reply (`Controls._did`, `Props.fly_shot`);
  a spear thrown or a fish pulled out flies at once.
- **To change the drawings**: edit the letters or the poses, run `godot --headless --path . --script res://tools/art/make_sprites.gd
  -- --all` (half a minute), then `--import`, and look at the pictures that changed. `tools/art/player/player_looks_art.gd` has the
  hair, the faces and the eyes set close, `player_wear_art.gd` what is worn on the head; clothes on the body follow the rows
  of the trunk (`PlayerArt._clothes`). The way there is in the library, `cloeverden-builds/character/simple-redraw/`.
- The deaths (`die_sit`, `die_back`, `die_face`, columns 107-118) are not drawn in the layers: `Figure._fall_down`
  (a row a build step, after `_lay_down`) makes each column of player.yaml `falls` from another column of the
  dressed figure (standing with the eyes shut, sitting, the sleeper), taken facing the row's way or from the
  front (`view: s`, lying on the back) or the back (`view: n`, face down), turned `turn` degrees round its
  feet (`Figure.fallen`: through a picture grown 4x by EPX, so no colour is made up; 90 is an exact turn),
  the head backwards or `ahead` to the screen's left or right (`fall_left`), the feet keeping their place,
  then outlined. A body longer than the frame's room is kept inside it and moved by `SpriteSheet.shifts`.
  Only the player's own figure gets them, and only while it lies dead (`Figure.falls`, `Player._falls_wanted`,
  `SpriteSheet.falls_made`; the body stands the few frames they take): built with every sheet they cost
  8-10 ms a frame on CI after each change of what is held (frame_test «action button», #1010). Others are gone at death.
- Looks (stage 3, PR 3 of the character editor): `src/shared/content/looks.gd` reads `player.yaml` `looks`
  (the skin's tones, the hair's and the eyes' colours by place in their lists; by id the hair styles, the brows, the
  shape of the eyes, `eye_shape`, how far apart they stand, `eye_gap` wide or close, the mouth, the beard, the marks on the
  face's skin, `face`, and what is worn on it, `on_face`; the brows, the mouth, the beard, `face` and `on_face` may be bare) and makes any look sound (`Looks.clean`: the server's check of what a
  newcomer sends, a save). The character keeps it in `Character.looks` (saved in `character`, {} until given): the
  server gives a new character the looks it comes in with (`Protocol.ENTER`, `ServerList.player_looks` from the
  «Персонаж» tab), single player `LocalHost.take_looks` after the save is read; a character met again keeps
  its own (it belongs to its world), but for the hair, the brows, the beard and the face, which a mirror changes (`Looks.MIRROR`, `Looks.at_mirror`, [placed.md](../crafting/placed.md) «Mirrors»); bots look random. It reaches the own client in `YOU` (the state) and the
  others as field 18 of `PEOPLE`. `Figure.dressed(gear, looks)` puts in the hair slot, bottom to
  top, `player/eyes/<eye_gap>.png` and `eyes/<eye_shape>.png` (over the body's own eyes), `face/<face>.png`,
  `mouth/<mouth>.png`, `beard/<beard>.png`, `hair/<hair>.png` (none for bald), `brows/<brows>.png` and
  `face/<on_face>.png`, drawn by `tools/art/player/player_looks_art.gd` (`LAYERS`: a folder each); what lies at the eyes has a
  second picture for eyes set close (`<option>_close.png`). A hair style that would stand out of a hat is drawn as a flatter
  one under it (`hair_in_hat`), but under a hat open above (`open_hats`); the hood of a cloak (`Figure.HOOD`) counts as a hat. A look of before 2026-12-27 names its beard as
  `face`: `Looks.clean` reads it into `beard`. A look at random (`Looks.random`, the bots' and the button «Random») has a
  beard, marks and things worn on the face seldom (`RARELY`). A colour of its own for the beard has no room: the shader swaps
  12 colours, 11 are used. The colours are the
  shader's (`shaders/looks.gdshaderinc`, in `sprite`, `sprite_water`, `sprite_mirror` and the preview's
  `figure_preview.gdshader`): the pictures are drawn in the default look's colours, and `Figure.paint` sets
  pairs of whole sRGB colours to swap (the skin's three, the hair's three, the iris, and stubble, freckle,
  blush and scar made of them, `Figure.MADE`). No other picture of the figure, the clothes or the tools held
  may use those colours (`view_sprites_test`). The sheet is not recoloured on the CPU: 475 thousand pixels a layer
  take seconds on a phone. The «Персонаж» tab
  (`character_page.gd`) has a tab of pictures for each (`looks_board.gd`, [../ui/screens.md](../ui/screens.md)).
- Builds (no sex is picked, every build is for everyone): the looks' `build`, thin, normal or stocky: the trunk a pixel
  narrower or wider each side and the hands with it (`PlayerArt.BUILDS`). `make_sprites.gd` draws every layer, the hands'
  marks and the clothes again in each and keeps a picture only where it differs from the plain one, which the game takes
  instead (`Figure._form_path`): `player/forms/<build>/<layer>.png`, clothes `worn/<look>/<build>.png` (a mod's clothes drawn
  once fit every build roughly). `Figure.dressed(gear, looks)` names the build's layers `forms/<build>/<layer>`; a figure
  takes its form from them (`Figure.form_of`) for the fists and the hands' places (`Figure.anchors(form)`), so tools are
  held where its hands are. The looks had a `figure` too till 2026-12-27 (straight, bust, curvy): `Looks.clean` leaves it out
  of an old save's or an older game's look.
- Looks that follow the life lived (`src/shared/game/player/looks_life.gd`, the user's picks of 2026-12-20; numbers in
  `player.yaml` `life`): the server runs `LooksLife.step` in `Character.update` every `WARM_EVERY` with the game
  days gone by and the sun on the skin (daylight, less under clouds, none under a roof or in a cave). Kept hungry
  (satiety under `hungry`) the build goes a step thinner along `builds` in `build_days`, kept full (`full` or
  more) a step stockier, else back to the build begun with in `return_days`; the player is told (`[looks_thinner]`,
  `[looks_stockier]`). A build acts on the body (`effects`): `Vitals.build_hunger` (satiety's pace),
  `Vitals.build_effort` (a jump and swimming) and `Character.build_warmth` (degrees added to what the air feels).
  The sun's average over `sun_days` tans the skin a step at each of `tan_at` (the look's `tan`, not picked:
  `Figure._colours` multiplies the skin's three colours by the step's `tan`). The hair grows a style longer every
  `hair_days` along `hair_grows`, a beard every `beard_days` along `beard_grows` (from bare only for one whose face
  has had a beard: `beardy`); a style changed by anything else (the mirror) restarts its time, as the rule
  remembers the style it last saw. Its state is the character's `looks_life` (in the save); a change of the looks
  emits `state_changed`, so the owner gets them in `YOU` and the others in `PERSON`. Shot `people-life` shows
  the steps side by side (shot key `people_looks`: rows of others' looks).

**Whether another player looks at the game** (`src/shared/game/player/presence.gd`, `src/client/presence_watch.gd`).
The client tells the server (request `presence` [why, ago], when it changes, at once when the game goes to the
background) why the player does not look: `hidden` (the game minimised or its page hidden, `Away`; also set by the
server when the connection is lost and the character lingers), `typing` (`Hud.typing`), `menu` (a system window over
the world, `Hud.system_menu_open`: the pause menu, the settings, the book, the map; not the bag, crafting
or a chest), `idle` (no key, tap or mouse for `Presence.IDLE_AFTER` 60 s, `CameraRig.idle`). The server keeps it on
the character (`presence`, `presence_at` on its clock; not saved; `""` again on rejoin) and sends it in the `person`
entry. Over another's figure (`Player.set_away`, `Others`): `menu` three small clouds go round the head, the far
half behind it (set back from the camera by `CLOUD_BEHIND`); `typing` three dots wave over the name; `idle` and
`hidden` look alike: no icon, the figure fades by the ordered dither of its texels (sprite.gdshader `fade`,
`Player.away_fade`: a fifth by the second minute, at most `FADE_MOST` 70 %), and after `Presence.TIMER_AFTER` a clock
and the minutes under the name (`[min]`, `[h_min]`). User's picks 2026-12-17 (library
`cloeverden-builds/multiplayer/away/`).
