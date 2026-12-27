# The game's presentation

`make_promo.py` makes the presentation from the game's own screenshots: the teaser, the screenshots, the key
art and the GitHub page's looping GIFs, each 16:9 (1920×1080) and 9:16 (1080×1920) where it applies. What goes in is `promo.json`; the shots it
names are entries of `tools/shot/shots.gd` (`promo-*`). The finished media live in the project library
(`cloeverden-builds/general/presentation/`), not in the repository; only the repository's README shows copies of
the key art, the four loops and three screenshots from `docs/media/`, and light copies of the weeks' videos
([below](#the-weekly-video)).

```
python3 tools/promo/make_promo.py shoot <frames dir>            # render every shot (Godot under xvfb), ~1.5 h
python3 tools/promo/make_promo.py build <frames dir> <out dir>   # assemble the videos and pictures, ~3 min
python3 tools/promo/make_promo.py teaser <frames dir> 16x9 <out.mp4>   # one part again
```

`shoot` runs `tools/shot.gd` four at a time (`GODOT=path`, default `godot`), once per orientation and
world (a `ground-*` shot is in the test world, so it runs apart), at a fixed 30 frames a second of game
time (`--fixed-fps`), so the clips play at the game's own pace however slow the rendering is. `build`
needs Pillow, ffmpeg and what `tools/art/logo/README.md` names: the logo on the titles and the key art is drawn by
`tools/art/logo` with the name in `project.godot` (`config/name`), so a renamed game needs only `build` again.

## promo.json

| Key | What it is |
|---|---|
| `fps`, `fade`, `crf` | the teaser's frame rate; the crossfade between its scenes, seconds; the video's quality for x264 (19 when left out, more is smaller and coarser) |
| `music` | the game's music theme (`tools/music_preview.gd`): its pieces by `seeds`, one after another (each some 25-35 s, the next coming in over the last `join` seconds of the one before), where in them the teaser starts, its fades |
| `teaser` | the scenes in order: a clip shot and how many seconds of it show (the clip has a few frames more) |
| `titles` | the short titles over the scenes, each with its seconds on the teaser's clock |
| `caption_y` | where the captions stand, a share of the height from the top (0.2; lower where a scene's subject is high in the picture) |
| `end` | the end card from `from` seconds (after the last scene has had a scene's time): the logo, `subtitle` (the slogan), an optional `platforms` line under it and an optional `link` |
| `screenshots` | the still shots, in order (`screenshots/NN-name-kind.png`) |
| `key_art`, `key_art_player` | the key art's shot; where the player stands in it, a share of its height from the top (the shot is rendered taller and its top cut out, so what stands north of the player shows under the title) |
| `loops`, `loop_fps` | the GIF loops' clip shots (960×540) and their frame rate; each GIF's end fades into its start |

## Shot keys the presentation uses

| Key | What it does |
|---|---|
| `frames_every` N, `frames_ms` 0 | N frames, one a frame of game time (the clips) |
| `settle` | the land round the view built at once before the picture and the frames |
| `track` N | the camera N cells off the player the way they walk (east when they do not; less than 0 behind them): the player stands on one spot of the picture as they go, the same in every scene, so the walk goes on across the cuts |
| `drift` [from, to, seconds] | as `track`, but on the teaser's clock (`walk_clock` at the clip's first frame): from `from` cells at the teaser's start to `to` at `seconds`, so the camera overtakes the walker over the whole teaser (on the right at the start, on the left at the end) and they stand on the same spot at each cut |
| `pan` [x, z] or N | the camera glides that many cells (x east, z south), or N cells the way the player walks, over the frames, `track` off the player halfway ([x, z, east, south]: those cells off them halfway); the camera is at its start for `run_up` frames (45) before the first, so the shadows and the land have caught up |
| `ease` N, `stop` N | the glide (or a turn, `spin_step`) slows from frame `ease` to a stop at frame `stop` (the last when left out), and stays (the closing scene, under the end card) |
| `tall` {keys} | keys that replace the shot's own in a picture taller than wide (the 9:16 render): the view is narrower (1080×1920 at `pixel_scale` 4 is ×7, 56 px a cell, some 19 cells across against 48), so `drift`, the boat's glide and the spring's deer are set for it apart |
| `shadows_all` | «high» shadows: the plants cast theirs too (`shadow_quality` 0–4 names any step of «Shadow quality») |
| `hands` {..., "in_right": true} | the thing in hand held in the right hand (in front of the body as they walk east: the storm's torch) |
| `strikes` [frames] | a lightning flash and bolt at those frames |
| `walk` pace, `walk_way` [x, z] | the player walks through the frames at that share of the walking pace (the bag never slows them), east (left to right, as every scene of the teaser) or that way |
| `walk_clock` T, `walk_rate` R | the legs on the teaser's clock: T its seconds at the clip's first frame, R the legs' share of their full pace (as they go at `walk` on level ground): one scene's steps go on in the next across the crossfade |
| `clear_path` [behind, ahead, margin] | no tree, bush or cactus along the walk that stands in the player's way or nearer the camera and would cover them on the picture (with `margin` cells round them; trunks and leaves gone too); what stands behind the way stays, so the woods keep their trees |
| `woods` | the player in the thickest of the woods round the place found (`place` a wooded biome such as "maple_wood") |
| `beasts` [[kind, x, z, state, "free"]], `beasts_hold`, `beasts_keep`, `coats` [n, …] | animals off the player, holding still in that state, or going about their life with "free" (deer graze, then flee as the walker comes near), with `beasts_hold` only from the first frame on, standing where they were put till then however long the land took to settle; a swimmer floats on water; the land's own animals are sent far away, with `beasts_keep` only those that would hunt the shot's (the fish of a river stay); `coats`: the look of each in turn (its breed's number, 0 first), else as the land gives it |
| `water` depth, `nudge` [x, z] | the player in water that deep; `nudge` moves the spot found that many cells |
| `place` "sea_palms" | a palm beach on a long east-west shore of the open sea, the sea south, the palms behind (places.south_coast) |
| `clear_trees` [west, north, east, south], or several such boxes | no trees nor bushes in that box of cells off the player (their trunks and leaves too): a glade to walk along with the trees beyond it in view |
| `stump` [x, z] | a stump that many cells off the player (with `cabin`) |
| `no_leaves` | no leaves blowing over the view |
| `cabin` | a modest log cabin at a forest's edge, a lantern by its door, the player before it, the ground before it level (no lone bumps) and its grass cut short (no tall grass over the player and the fire) |
| `edge` | the player at a forest's edge: open ground, the trees behind |
| `plant` [[species, x, z, size]] | trees grown that many cells off the player on the ground found (no flattened clearing); `size` 0..1 for a young one (a spruce of 0.4 is some ten cells tall, its top in a 9:16 frame) |
| `grove_of` | the densest grove of a plant (cacti) |
| `find` + `find_margin` | a meadow, a lawn or a field of ears, the same cover that many cells round |
| `wear` | the player dressed (the shot waits for the dressed figure to be drawn); a thing may be [thing, dye] |

## The weekly video

`make_weekly.py` makes the short video of a week's novelties: 9:16 (1080×1920), some 30-45 s, a scene a
novelty with its caption in English, the game's own music (a piece of a theme of `tools/music_preview.gd`
seeded by the date, so every week's tune is new) and the logo at the end, as in the teaser. A week is a pair of
files in `weekly/`: `<date>.json` (the scenes, captions, music, end card) and `<date>.gd` (its shots, in the
keys of `tools/shot/shots.gd`, taken by `tools/shot.gd --shots`). The videos live in the project library
(`cloeverden-builds/video/weekly/<date>/`).

```
python3 tools/promo/make_weekly.py news 2026-12-08 2026-12-15            # the week's «What's new» lines of merged PRs
python3 tools/promo/make_weekly.py shoot <date> <frames dir> [shot ...]  # a Godot run a shot, two at a time, ~5 min each
python3 tools/promo/make_weekly.py board <date> <frames dir> <out.png>   # the storyboard: 3 frames a scene, the end card
python3 tools/promo/make_weekly.py build <date> <frames dir> <out.mp4>   # the video, ~2 min
python3 tools/promo/make_weekly.py music <date> <video.mp4> <out.mp4>    # the week's music laid anew over a built video, picture kept
python3 tools/promo/week_media.py <video.mp4> <name> "<title>" <second> [<second> ...]   # the finished video for the README
```

`shoot` runs the game on a clock of its own (`clip_clock.c`, built with `cc` into the frames dir and preloaded): what asks
the machine's time (a beast's fall, a float, a fire) goes at the clip's pace, however long a frame takes to draw. A quick
proof of a clip: `tools/shot.gd` with `--every N` draws and saves only each Nth frame.

The order of a week: `news` → pick 5-7 novelties that show well (new first, then improved and fixed) → write the
pair of files → `shoot` → `board` and a draft `build` to the user (scenes reshot after their notes) → after their «ok», the
final `build` (`weekly-<date>.mp4`). Every scene shows a character of its own (looks, clothes, colours, things worn), and every shot has high-quality shadows (`"shadow_quality": 4` in the week's `CLIP`; the owner's rule since 2026-12-16).

`--no-warm`, which `shoot` always gives, leaves out the building of the shaders ahead, a minute and more of every run
without a GPU. A clip played by `film` is set up without drawing, two minutes less.

The README shows the finished videos of each week: `week_media.py` puts a light copy (1080×1920, some 5 MB) and a
poster (one frame, or four side by side for the video of a whole week, each at the `<second>` given, over a band
with a title of at most 11 letters a frame) into `docs/media/weeks/` and prints the line for the week in
[docs/WEEKLY_NEWS.md](../../docs/WEEKLY_NEWS.md); then `python3 tools/doc_index.py`. The poster opens the video on
the game's site, which gets it with main's next build. The name is the video's date and theme (`2026-12-18-farm`).

| Key of `<date>.json` | What it is |
|---|---|
| `week` | the first and the last day the video covers |
| `scenes` | in order: `shot`, its `seconds` (scenes crossfade over `fade`, 0.5 s), `kind` (new, improved, fixed, optimized: the badge over the caption), `title` (the caption), `prs` (where it came from), `badge` (a text of its own over the caption instead of the kind's, such as the distance walked), `icon` (an item's icon, "mod:name", in place of the badge: a video that tells of no news) |
| `music` | `theme` (content/music/data/music.yaml), `seeds` (two pieces, by default the date's), `from`, `join`, `fade_in`, `fade_out` as the teaser's; or `score`: a piece written out note by note for this video (`tools/promo/weekly/<date>.score.yaml`, a section a scene, its format at `_score` in `tools/music_preview.gd`), played whole from the first frame with the game's notes |
| `caption_y` | where the captions stand, a share of the height from the top (0.2; lower where a scene's subject is high in the picture); a scene may have one of its own |
| `end` | the end card over the last `seconds` of the last scene: the logo, `subtitle`, a `line` under it (the week); `greeting` [line, ...] a holiday's wish in place of the subtitle, `y` the logo's place (a share of the height), `dim` how dark the scene goes under it (0.5) |
| `caption_to` | in a scene: the caption is gone by that second of it (a window opens in its place) |

Shot keys the weekly shots added:

| Key | What it does |
|---|---|
| `lilies` C | the plants of still water grow thick, on a share C of the cells, without their clumps |
| `looks` {...} | the player in looks of their own (Looks: build, figure, skin, hair, hair_colour, eyes, face, on_face); with `wear`, every scene a figure of its own |
| `band` [[gear, looks], [gear, looks]] | the two others of `team` "band" (drum, gusli) dressed ({slot: item}) and in looks of their own |
| `wind_turn` [angle, from, to] | the wind turns smoothly from `wind` to that angle between those frames; the weather vanes follow |
| `pave` [[material, x0, z0, x1, z1], ...] | boxes of cells off the player laid with paving, boardwalk, a path or another ground (`resources:sand` over a dark patch); under open water its bed |
| `walk_ease` [first, last] | the walker slows from its pace to a stop between those frames |
| `walk_turns` [[frame, x, z], ...] | the walker pushes another way from each of those frames on |
| `cam_hold` [x, z] | the camera stays put from the first frame, that many cells off the player |
| `rink` [west, north, east, south] | a flat sheet of water (ice in winter) that many cells round the player, a cell under the level `y` |
| `bank` [x0, z0, x1, z1, bend] | that box of cells off the player made level ground at the water's height (`y`), its south edge winding up to `bend` cells out: a low shore for a `rink` in place of the cliff its edge cuts |
| `ice_deep` N | with `thin_ice`, thin ice with at least N levels of water under it (one falling through swims, not wades) |
| `ice_from` [x, z] or N | with `thin_ice`, the player set that many cells off the thin ice; N: on thick ice N cells off, the walk turned back toward the thin ice |
| `ice_break` F | at frame F the ice under the player gives way, the columns round the feet too |
| `acts` [[first, last, what, ...], ...] | the player does something through those frames: "chop" [dx, dz] strikes the tree there until it falls, "build" holds the build mode's button (a blueprint built at the hands' pace), "haste" [x] makes the hands' work x times faster (the playtest pace), "die" [fall] dies falling that way (the death window kept off), "front" [facing, item] presses the action button once facing that way (a net swung at a butterfly before them; only while `item` is still in the hand when named), "shake" shakes the tree `shake_tree` stood the player by (with it the shake comes inside the clip, and the tall grass round the player is cut short instead of the grass hidden), "swing" swings the tool in hand, "dig" digs the wet sand the `shellfish` key found (with `shellfish_by` 1 the player stands right by it) |
| `felled` [[x, z], ...], `stump_of` | stumps of felled trees (`stump_of`, an oak) that many cells off the player, after `clear_trees` (honey fungus comes up by thick ones in autumn) |
| `stock` [[item, count], ...] | things put in the bag (the materials a blueprint takes) |
| `trodden` [half, sway, south] | the trodden path's third number: how many cells south of the player it runs (2; 0 under their feet) |
| `put` [..., {"moths": true}] | a fire on the nearest spot whose fire draws moths (one fire in three does) |
| `home` [w, h] | a log home of that size with a tiled roof and windows, nothing inside, the player in it five cells from its south wall (the layers' «Срез за спиной» thins the roof over the room's back); `put` things stand on its floor |
| `put` [..., {"text": "made"}] | a canvas or a rug with the picture it is made with (Picture.made) |
| `redye` [[frame, dx, dz, dye], ...] | the thing set down nearest that many cells off the player dyed at that frame as a vat near dyes it (Placed.dye) |
| `mow` [x0, z0, x1, z1] | tall grass in that box of cells off the player cut short (no grass over the legs or over what is set down) |
| `film` f | the clip played by a function of the shots' script, `f(film, frame)`, called before each frame (`tools/shot/film.gd`): the interface laid out as on a phone, finger taps and holds with their marks, the stick, led along a line of points where asked (`towards`), a PC's pointer, clicks and keys, a day passing in seconds (its light without the bands' flicker, the clock running), the fog's thickness and depth, the glint on the interface's frames without the game's steps and its sparks on the clip's clock, the screen with the clock |
| `film_lead` N | the frames `film` plays before the kept ones (24): the stage is set in the first |
| `clear_glass` | no frost over the screen, however hard the frost (as the photo mode clears it) |
| `garden` {fence, wicket, open, yard, cut} | a kitchen garden off the player: a fence round the box [x0, z0, x1, z1] with a wicket at [x, z] (left open with `open`), the tall grass and shrubby plants inside it and in the `cut` box mown; with `yard` true what stands inside the fence (a house) stays |
| `garden` {..., "gaps": [[x, z], ...]} | no fence on those cells (a ditch or a path goes through) |
| `no_lights` | the lanterns round the player taken in (the cabin's by its door, by day) |
| `clear_leaves` true or [x0, z0, x1, z1] | with `clear_trees`: the cells of leaves left in its box (or this one) taken away |
| `litter` true | the leaves fallen under the trees `clear_trees` and `clear_leaves` take away stay on the ground (else they go with their crowns): an autumn yard |
| `remesh` | every chunk round the view built again from what the world holds after the staging |
| `giants` [[x, z], ...] | with `ripe_beds`: the four ripe beds from that cell grown into their crop's giant by the rules |
| `level` [x0, z0, x1, z1, up] | the land in that box of cells off the player brought to the level they stand on (`up` levels over it), earth under turf, as a gardener levels a plot: a yard for a house; the player's own level as low as a river's water, and a ditch dug from it fills |
| `houses` [[blueprint, x, z, opts], ...] | a blueprint of the game (`core:cabin`, `core:brick_house`...) standing finished, its middle that many cells off the player; opts `parts` {part: item} swaps its materials (`{"roof": "materials:planks"}`) |
| `beds` [[x, z, width, depth, seed, grown, wet], ...] | beds off the player sown with that seed, grown to that share, wet or dry |
| `route` [[frame, x, z], ...] | the walker's way through the clip: at that frame that many cells off their first place, slowing down and speeding up between points; frames below 0 are the run-up |
| `camera` [[frame, x, z], ...] | the camera on a way of its own, told the same way (the walker moves in the picture) |
| `pickup` false | in a clip with a `route`, `camera` or `mates` the feet take what lies near by themselves, as in play; false leaves it lying (fruit shaken off a tree) |
| `dice` N | the same luck in every take of such a clip (where shaken fruit falls); another number, another luck: try several with `--every 7` side by side |
| `mates` [{gear, looks, hands, route, water, face}, ...] | other players at work: each on a `route` of theirs, dressed, watering the beds at [frame, x, z] of `water` with the can in hand |
| `year` [[frame, day, sun], ...] | the seasons sped up: the days since the start of the first spring and the sun's time at that frame; leaves, blossom, fruit and snow follow |
| `year_snow` [[frame, 0..1], ...] | how much snow lies through a `year`, instead of the season's own (which comes and goes in 3 frames there): the ground whitens between 0.2 and 0.5 |
| `acts` of the garden | "tend" [x, z] the tool in hand on that cell once (a ditch's cell dug, a bed watered), "sweep" [reach, x, z, every] it works the beds that need it, "tree" [x, z] the tool or bare hands on that tree, "farm" ["water", "reap" or ""] the farming mode, "grow" [days] the beds grow that many days a frame, "weeds" [days, share], "giant" [x, z], "sprout" ["young" or "grown"] the stump of `felled` grows back |
| `drops` [[item, x, z], ...] | things lying on the ground that many cells off the player (an item id alone: in a row before them) |
| `away` [[why, ago, [x, z], gear, looks, name, state, facing, hands, dyes, line], ...] | with `team` "away": the others where it says, dressed, in looks of their own, sitting (`state` "sit") or standing, not looking at the game for `why` ("menu", "typing", "hidden", "idle"; "" looks) since `ago` seconds, `hands` [right, left] in them, the clothes of `dyes` {slot: dye} dyed, a rod's `line` in the water that many cells off the player |
| `crew` {..., "fell", "name", "dress"} | the crew's lead named and dressed ([gear, looks]) fells the tree after `fell` swings, away from him (the logs with it) |
| `acts` "hold" [near], "work" [dx, dy, dz], "take" [item], "turn" [facing] | the action button held through those frames and let go after the last, or as a beast comes within `near` cells (a bow drawn and shot, a strong blow, a rod cast or pulled); a finger held on the cell that many off the player's first place (the right tool comes to the hand by itself); an item taken from the bag into the hand; the player turned to that side ("s" the viewer) |
| `acts` "go" [kind, dx, dz], "provoke" [kind], "lure" [kind, dx, dz] | the beasts of that kind walk to the spot that many cells off the player, or go for them; a fish that many cells off the float comes to the bait (each cell of its way under water at least two deep) |
| `acts` "days" [days, satiety] | that many days fly by through those frames, eased at both ends and slower at each sunrise and sunset, the player kept that full; the nights are alike with `moon` |
| `beasts` [[..., "free" or "", health], ...] | with a sixth number the beast has that much health left (one that falls to a single blow) |
| `looks_life` {...} | how far the looks that follow the life lived have come (`LooksLife`: beardy, face_days, hair_days, face_seen, hair_seen): with "days" they change inside the clip |
| `walk_pace` [[frame, share], ...] | the walker's pace, a share of `walk`, eased from each frame to the next: walk, stop, walk on |
| `holes` [[x, z], ...] | open holes in the ice that many cells off the player, who is stood on the ice or its shore |
| `acts` "drink" [mugs], "train" [dx, dz] | strong drink taken at that frame (the reel and the blur come in from there); a shot at the straw target or a blow at the dummy that many cells off |
| `photo` {..., "cycle": [every, [filter, ...]]} | the photo mode's filter changed every that many frames through the clip |
| `cups` [[x, z], ...] | cups full of sap on the trunks that give it (the hevea, `plant`) nearest those cells off the player, on the side seen |
| `acts` "leap" [n], "spear" [dx, dz] | the n-th nearest fish of a run leaps at that frame; the nearest one swims to that many cells off the player, and the leister in the hand is thrust at it till it is taken (by the game's own chance) |
| `aside` [x, z] | the camera that many cells off the player all along, over `track` (a high bank over a boat in view) |
| `acts` "cry" [kind, n, seconds] | the n-th beast of that kind cries out at that frame for so long (a wolf raises its muzzle and howls) |
| `acts` of building | "finger" [[frame, x, y, z], ...]: a finger down at the first frame, moved (eased) through those points off the player's first cell and lifted at the last (with `touch`): a stroke of the build mode, a copy's box, a copy or a blueprint carried and laid; "shape" kind, {roof 1 shed, 2 gable, 3 hipped, block, height}; "ready" id, {repeats, swaps, furnish}: a ready blueprint taken under the finger; "copy": the copy tool with nothing taken; "turn", "mirror", "repeats" n: what is held; "raise" n: n blocks and things of the blueprint near built a frame, the materials free (a time-lapse); "leave": out of the build mode |
| `acts` at home | "light" item, [x, y, z], hang (Placed.HANG_*: 1..4 the wall to the north, east, south, west, 5 the ceiling): a light of the bag set down or hung there; "tap" [x, y, z]: the thing there tapped (a seat sat on, a door opened); "look" {hair, hair_colour, face, on_face}: a new look at the mirror nearest; "go" [[frame, x, z], ...]: the player walks (eased) through those points off their first cell (with `walk` 0.0); "face" [[frame, way], ...]: the player standing turns to those ways ("n", "ne" ...) |
| `set_in` [[item, [x, y, z], turn], ...] | doors and windows set into the walls `flights` built, furniture, by hand (Placed.put_at) that many cells off the player; the blocks they take out of the walls are picked up |
| `flights` [..., [form, kind, from, to, height, block, false, true]] | with the eighth field true a figure drawn over uneven ground is cut into the slope and stood on it (a terrace on posts), as a stroke of the build mode is |
| `stand_on` [x, y, z] | the player put on what was built, that many cells off their first place (a terrace over a slope) |
| `laid` {at, lay: [[item, how many, recipe, share, needs, n], ...], closed} | what lies in the station near (food on a campfire) with that share of its work done; a sixth number: which of the stations of that kind there |
| `flock` [[kind, breed, x, z, {how}], ...] | the player's own animals, the only ones there, standing until the act "awake"; how: "asleep", "rough" (a night in the open), "coop" (asleep in the coop nearest, out of sight until the act "out"), "flip" (looks the other way), "follows", "sits" (broods); the rest at `_place_flock` in `tools/shot/shot_acts.gd` |
| `acts` of the yard (n: an animal by its place in `flock`) | "awake" [n, ...]: they go about their life by the game's rules; "tend" n: a tap on it with what is in the hand (shears, a bucket, food; the bare hand strokes); "whistle": the player whistles, those that hear it come; "out" n, [x, z]: out of its coop and off to that place; "call" n: its voice; "grown" n, share: so much of its fleece or milk has grown; "raid" n, kind, [x, z]: a beast of the night comes for it from there |
| `acts` "draw" kind, from, to, {block, height, form}; "lay" station, [as in `laid`] | a figure of the build mode left as a ghost, cut into a slope as `flights` does; a thing laid into the station near the player, to be worked on by itself |
| `search_from` [x, z] | the searches for the spot (`place`, `cave_kind`...) start from that cell, not from the spawn: a biome's heart far off |
| `walk_plan` [[frame, x, z], ...] | from each of those frames the walker pushes that way at that pace (the push's length; [frame, 0, 0] stands), each change eased over 8 frames; frames below 0 are of the run-up (`walk_lead`) |
| `cam_soft` N | the camera of `pan`, `track` comes after the player over about N frames: a hop or a step of theirs is no jolt of the picture |
| `ride_way` [x, z] | the way the vessel of `ride` lies at its launch: under way from the first frame, no turning on the spot |
| `ride_from` [x, z] | the cell of the world the vessel of `ride` starts its run-up at: a river's flow carries it off while the land settles |
| `surf` N | the surf's clock at the first frame (it waits there through the run-up), in waves: of every seven the fourth (from 3.0) is the biggest, and a wave runs up the sand in its first quarter |
| `built` true | the land changed in a frame is built, lit by the fires and drawn again before its picture is taken: without it a cell dug is a hole for one frame, by a fire a black one for three |
| `walk_lead` N | the walker walks N frames before the first one instead of 20 (a trail of footprints behind them) |
| `vein` {"ores": [[item, dx, dy, dz], ...], "ledge": [x0, y0, z0, x1, y1, z1], "level": 9} | ore in the natural stone cells that many off the player, the digging skill that high, the sense of ore answering every blow, the stone dug flying into the bag; `ledge`: that box of the rock is away first (a step in the wall: ore behind it is seen whole from above once a blow lays it bare) |
| `hands` {..., "other": ""} | nothing in the other hand |
| `acts` "cells" [[[dx, dy, dz], ...], rest], "rope", "tap_cell" [dx, dy, dz] | those cells off the feet's first cell (dy -1 the ground under them) dug one after another with the hand's tool, `rest` frames at least a blow; the rope with a hook thrown onto the cliff ahead; one tap on that cell (water with bare hands: a drink) |
| `company` [{...}, ...] | other players of the clip (`tools/shot/shot_company.gd`), all cells off the player's place at its start: `name`, `at` [x, z], `face` [x, z], `gear` {slot: item}, `dyes` {slot: dye}, `looks`, `hold` (an item in the hand), `mate` (of the player's team: a green name), `walks` [[first, last, [x, z], ...], ...] (through those points between the two frames, the pace easing in and out; frames below 0 are the run-up) and `does` [[frame, what, ...], ...]: "face" [x, z], "hold" item, "wear" slot, item ("" taken off) and dye, "reach" [x, z] (a thing put in or taken there), "gesture" name [frames] (`Gestures`; "play_pipe", "play_drum", "play_gusli" play), "say" words or a `[key]` [frames] (a balloon over the head), "call" [x, z] (the team called there) |
| `walks`, `does` of the shot | the same for the player: `does` also "lay" item [x, z] and "take" (nothing lying near is picked up before that frame), "note" (the nearest hung note opens), "tune" number (a sheet of notes opens), "shut" (that window closes), "tap" text [frames] (a finger on the button that shows it, a `[key]` or its tooltip's), "ask" name (that one offers a trade), "trade" [name, mine, theirs, I agree, they agree] (things as [item, count]) or [] (it is over); a bottle of one's own (`sea_bottle` its note, `sea_cast` true) is thrown into the sea at `cast_frame` |
| `does`: "set" item [x, z] {more}, "hang" item [x, z], "light" item [x0, z0, x1, z1] lit, "snow" [x, z], "face" [x, z] | of the player or of one of the company, inside the clip: a thing set down there as the game sets it (`more` of its record), one hung on the wall north of that cell, every `item` of the box changed for `lit` (lanterns lighting up), a puff of snow, the player turned that way ([0, 0] lets go) |
| `strides` [frames, of them a push] of one of the `company` | a skater: the legs go through the push, then the body glides on |
| `aurora_rise` [first, last, from, to] | the northern lights grow from one strength to the other between those frames |
| `eye` {at, walks} | the camera at `at` cells off the player's place, on a way of its own (`walks`), not on the player |
| `hud_only` ["names", "calls", "window", "asks", "chat", "bag"] | only these parts of the interface are drawn in the frames |
| `wear_dyes` {slot: dye} | what the player wears dyed |
| `note_on_tree` [by, author, words, up] | a note hung on the south side of the nearest trunk (`up` cells higher), the player set three cells south of it |
| `frames_only` [frame, ...] | a look at a clip's staging: only these of its frames are drawn and saved (`shot.gd --look`: a clip whole but quick, nothing drawn till its first picture) |
| `wear` [[item, dye], ...] | a garment dyed as at a vat |
| `day_lapse` [from, to, first, last] | the day goes by through the clip: the sun's time (as `time`) from `from` to `to` between those frames, eased in and out, the shadows (`sun_steps` 0: without the game's steps) and the light's colour with it, the faces lit as halfway (else all the flat ground steps to the next band of light in one frame); a hoarfrost pinned by `hoar` melts as the morning takes it |
| `on_ice` [[x, z], ...] | the player stands on a lake's ice, open holes cut in it that many cells off them (`[]`: none); with `at` on the lake and its ice's level `y` |
| `acts` "gesture" [name, who] | a gesture ("sit", a cold's "sneeze"...) made through those frames by the player, or by the one of number `who` of `away` |
| `no_marks` | nothing hangs over the player's head: no icon of a gesture, no letters of sleep |

A journey video (`weekly/2026-12-19-world.json`) ends on a map: `python3 tools/promo/world_map.py <date> <frames dir>`
after `shoot` draws the json's `map` scene, the land from above (`tools/map.gd`) with the way from `home` through every
scene's spot (read from the shots' logs) drawn over the clip, and prints the way walked to each scene for the badges.
