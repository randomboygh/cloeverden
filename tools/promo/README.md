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
needs Pillow and ffmpeg. The game's name on the titles and the key art is read from `project.godot`
(`config/name`): a renamed game needs only `build` again.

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
| `pan` [x, z] or N | the camera glides that many cells (x east, z south), or N cells the way the player walks, over the frames, `track` off the player halfway; the camera is at its start for `run_up` frames (45) before the first, so the shadows and the land have caught up |
| `ease` N, `stop` N | the glide (or a turn, `spin_step`) slows from frame `ease` to a stop at frame `stop` (the last when left out), and stays (the closing scene, under the end card) |
| `tall` {keys} | keys that replace the shot's own in a picture taller than wide (the 9:16 render): the view is narrower (1080×1920 at `pixel_scale` 4 is ×7, 56 px a cell, some 19 cells across against 48), so `drift`, the boat's glide and the spring's deer are set for it apart |
| `shadows_all` | «high» shadows: the plants cast theirs too (`shadow_quality` 0–4 names any step of «Shadow quality») |
| `hands` {..., "in_right": true} | the thing in hand held in the right hand (in front of the body as they walk east: the storm's torch) |
| `strikes` [frames] | a lightning flash and bolt at those frames |
| `walk` pace, `walk_way` [x, z] | the player walks through the frames at that share of the walking pace (the bag never slows them), east (left to right, as every scene of the teaser) or that way |
| `walk_clock` T, `walk_rate` R | the legs on the teaser's clock: T its seconds at the clip's first frame, R the legs' share of their full pace (as they go at `walk` on level ground): one scene's steps go on in the next across the crossfade |
| `clear_path` [behind, ahead, margin] | no tree, bush or cactus along the walk that stands in the player's way or nearer the camera and would cover them on the picture (with `margin` cells round them; trunks and leaves gone too); what stands behind the way stays, so the woods keep their trees |
| `woods` | the player in the thickest of the woods round the place found (`place` a wooded biome such as "maple_wood") |
| `beasts` [[kind, x, z, state, "free", health]], `beasts_hold`, `beasts_keep`, `coats` [n, …] | animals off the player (with a sixth number that much health left), holding still in that state, or going about their life with "free" (deer graze, then flee as the walker comes near), with `beasts_hold` only from the first frame on, standing where they were put till then however long the land took to settle; a swimmer floats on water; the land's own animals are sent far away, with `beasts_keep` only those that would hunt the shot's (the fish of a river stay); `coats`: the look of each in turn (its breed's number, 0 first), else as the land gives it |
| `water` depth, `nudge` [x, z] | the player in water that deep; `nudge` moves the spot found that many cells |
| `place` "sea_palms" | a palm beach on a long east-west shore of the open sea, the sea south, the palms behind (places.south_coast) |
| `clear_trees` [west, north, east, south] | no trees nor bushes in that box of cells off the player (their trunks and leaves too): a glade to walk along with the trees beyond it in view |
| `stump` [x, z] | a stump that many cells off the player (with `cabin`) |
| `no_leaves` | no leaves blowing over the view |
| `cabin` | a modest log cabin at a forest's edge, a lantern by its door, the player before it, the ground before it level (no lone bumps) and its grass cut short (no tall grass over the player and the fire) |
| `edge` | the player at a forest's edge: open ground, the trees behind |
| `plant` [[species, x, z]] | trees grown that many cells off the player on the ground found (no flattened clearing) |
| `grove_of` | the densest grove of a plant (cacti) |
| `find` + `find_margin` | a meadow, a lawn or a field of ears, the same cover that many cells round |
| `wear` | the player dressed (the shot waits for the dressed figure to be drawn); an entry is an item or [item, dye] |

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
proof of a clip: `tools/shot.gd` with `--every N` draws and saves only each Nth frame. `--no-warm` builds no shader ahead
(a minute and more of a run without a GPU), each when first drawn: `shoot` always goes so, a clip shows no hitch of it.

The order of a week: `news` → pick 5-7 novelties that show well (new first, then improved and fixed) → write the
pair of files → `shoot` → `board` and a draft `build` to the user (scenes reshot after their notes) → after their «ok», the
final `build` (`weekly-<date>.mp4`). Every scene shows a character of its own (looks, clothes, colours, things worn), and every shot has high-quality shadows (`"shadow_quality": 4` in the week's `CLIP`; the owner's rule since 2026-12-16).

The README shows the finished videos of each week: `week_media.py` puts a light copy (1080×1920, some 5 MB) and a
poster (one frame, or four side by side for the video of a whole week, each at the `<second>` given, over a band
with a title of at most 11 letters a frame) into `docs/media/weeks/` and prints the line for the week in
[docs/WEEKLY_NEWS.md](../../docs/WEEKLY_NEWS.md); then `python3 tools/doc_index.py`. The poster opens the video on
the game's site, which gets it with main's next build. The name is the video's date and theme (`2026-12-18-farm`).

| Key of `<date>.json` | What it is |
|---|---|
| `week` | the first and the last day the video covers |
| `scenes` | in order: `shot`, its `seconds` (scenes crossfade over `fade`, 0.5 s), `kind` (new, improved, fixed, optimized: the badge over the caption), `title` (the caption), `prs` (where it came from), `badge` (a text of its own over the caption instead of the kind's, such as the distance walked), `caption_y` (its caption's own height, where the video's stands on what the scene shows) |
| `music` | `theme` (content/music/data/music.yaml), `seeds` (two pieces, by default the date's), `from`, `join`, `fade_in`, `fade_out` as the teaser's; or `score`: a piece written out note by note for this video (`tools/promo/weekly/<date>.score.yaml`, a section a scene, its format at `_score` in `tools/music_preview.gd`), played whole from the first frame with the game's notes |
| `caption_y` | where the captions stand, a share of the height from the top (0.2; lower where a scene's subject is high in the picture) |
| `end` | the end card over the last `seconds` of the last scene: the logo, `subtitle`, a `line` under it (the week) |

Shot keys the weekly shots added:

| Key | What it does |
|---|---|
| `lilies` C | the plants of still water grow thick, on a share C of the cells, without their clumps |
| `looks` {...} | the player in looks of their own (Looks: build, figure, skin, hair, hair_colour, eyes, face, on_face); with `wear`, every scene a figure of its own |
| `band` [[gear, looks], [gear, looks]] | the two others of `team` "band" (drum, gusli) dressed ({slot: item}) and in looks of their own |
| `wind_turn` [angle, from, to] | the wind turns smoothly from `wind` to that angle between those frames; the weather vanes follow |
| `pave` [[material, x0, z0, x1, z1], ...] | boxes of cells off the player laid with paving, boardwalk or a path into the ground |
| `walk_ease` [first, last] | the walker slows from its pace to a stop between those frames |
| `walk_turns` [[frame, x, z], ...] | the walker pushes another way from each of those frames on |
| `cam_hold` [x, z] | the camera stays put from the first frame, that many cells off the player |
| `rink` [west, north, east, south] | a flat sheet of water (ice in winter) that many cells round the player, a cell under the level `y` |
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
| `garden` {fence, wicket, open, cut, gaps} | a kitchen garden off the player: a fence round the box [x0, z0, x1, z1] with a wicket at [x, z] (left open with `open`), the tall grass and shrubby plants inside it and in the `cut` box mown; no fence on the cells `gaps` [[x, z], ...] |
| `no_lights` | the lanterns round the player taken in (the cabin's by its door, by day) |
| `clear_leaves` true or [x0, z0, x1, z1] | with `clear_trees`: the cells of leaves left in its box (or this one) taken away |
| `remesh` | every chunk round the view built again from what the world holds after the staging |
| `giants` [[x, z], ...] | with `ripe_beds`: the four ripe beds from that cell grown into their crop's giant by the rules |
| `drops` [[item, x, z], ...] | things lying on the ground that many cells off the player (an item id alone: in a row before them) |
| `away` [[why, ago, [x, z], gear, looks, name, state, facing], ...] | with `team` "away": the others where it says, dressed, in looks of their own, sitting (`state` "sit") or standing, not looking at the game for `why` ("menu", "typing", "hidden", "idle"; "" looks) since `ago` seconds |
| `crew` {..., "fell", "name", "dress"} | the crew's lead named and dressed ([gear, looks]) fells the tree after `fell` swings, away from him (the logs with it) |
| `acts` "hold" [near], "work" [dx, dy, dz], "take" [item], "turn" [facing] | the action button held through those frames and let go after the last, or as a beast comes within `near` cells (a bow drawn and shot, a strong blow, a rod cast or pulled); a finger held on the cell that many off the player's first place (the right tool comes to the hand by itself); an item taken from the bag into the hand; the player turned to that side ("s" the viewer) |
| `acts` "go" [kind, dx, dz], "provoke" [kind], "lure" [kind, dx, dz] | the beasts of that kind walk to the spot that many cells off the player, or go for them; a fish that many cells off the float comes to the bait (each cell of its way under water at least two deep) |
| `acts` "days" [days, satiety] | that many days fly by through those frames, eased at both ends and slower at each sunrise and sunset, the player kept that full; the nights are alike with `moon` |
| `looks_life` {...} | how far the looks that follow the life lived have come (`LooksLife`: beardy, face_days, hair_days, face_seen, hair_seen): with "days" they change inside the clip |
| `walk_pace` [[frame, share], ...] | the walker's pace, a share of `walk`, eased from each frame to the next: walk, stop, walk on |
| `holes` [[x, z], ...] | open holes in the ice that many cells off the player, who is stood on the ice or its shore |
| `acts` "drink" [mugs], "train" [dx, dz] | strong drink taken at that frame (the reel and the blur come in from there); a shot at the straw target or a blow at the dummy that many cells off |
| `photo` {..., "cycle": [every, [filter, ...]]} | the photo mode's filter changed every that many frames through the clip |
| `acts` of building | "finger" [[frame, x, y, z], ...]: a finger down at the first frame, moved (eased) through those points off the player's first cell and lifted at the last (with `touch`): a stroke of the build mode, a copy's box, a copy or a blueprint carried and laid; "shape" kind, {roof 1 shed, 2 gable, 3 hipped, block, height}; "ready" id, {repeats, swaps, furnish}: a ready blueprint taken under the finger; "copy": the copy tool with nothing taken; "turn", "mirror", "repeats" n: what is held; "raise" n: n blocks and things of the blueprint near built a frame, the materials free (a time-lapse); "leave": out of the build mode |
| `acts` at home | "light" item, [x, y, z], hang (Placed.HANG_*: 1..4 the wall to the north, east, south, west, 5 the ceiling): a light of the bag set down or hung there; "tap" [x, y, z]: the thing there tapped (a seat sat on, a door opened); "look" {hair, hair_colour, face, on_face}: a new look at the mirror nearest; "go" [[frame, x, z], ...]: the player walks (eased) through those points off their first cell (with `walk` 0.0); "face" [[frame, way], ...]: the player standing turns to those ways ("n", "ne" ...); "gesture" name: a gesture to the clip's end, no icon over the head |
| `set_in` [[item, [x, y, z], turn], ...] | doors and windows set into the walls `flights` built, furniture, by hand (Placed.put_at) that many cells off the player |
| `flights` [..., [form, kind, from, to, height, block, false, true]] | with the eighth field true a figure drawn over uneven ground is cut into the slope and stood on it (a terrace on posts), as a stroke of the build mode is |
| `stand_on` [x, y, z] | the player put on what was built, that many cells off their first place (a terrace over a slope) |
| `level` [x0, z0, x1, z1, up] | the land in that box of cells off the player brought to the level they stand on (`up` levels over it): bumps cut away, hollows filled, turf on top; the water and the sand at that level stay |
| `houses` [[blueprint, x, z, {"parts": {part: item}}], ...] | ready blueprints built with their middles that many cells off the player, of other materials when `parts` says so |
| `laid` [[item, how many, recipe, share, needs, n], ...] | what lies in the station near (food on a campfire) with that share of its work done; a sixth number: which of the stations of that kind there |
| `flock` [[kind, breed, x, z, {how}], ...] | the player's own animals, the only ones there, standing until the act "awake"; how: "asleep", "rough" (a night in the open), "coop" (asleep in the coop nearest, out of sight until the act "out"), "flip" (looks the other way), "follows", "sits" (broods); the rest at `_place_flock` in `tools/shot/shot_acts.gd` |
| `acts` of the yard (n: an animal by its place in `flock`) | "awake" [n, ...]: they go about their life by the game's rules; "tend" n: a tap on it with what is in the hand (shears, a bucket, food; the bare hand strokes); "whistle": the player whistles, those that hear it come; "out" n, [x, z]: out of its coop and off to that place; "cry" n; "grown" n, share: so much of its fleece or milk has grown; "raid" n, kind, [x, z]: a beast of the night comes for it from there |
| `acts` "draw" kind, from, to, {block, height, form}; "lay" station, [as in `laid`] | a figure of the build mode left as a ghost, cut into a slope as `flights` does; a thing laid into the station near the player, to be worked on by itself |
| `search_from` [x, z] | the searches for the spot (`place`, `cave_kind`...) start from that cell, not from the spawn: a biome's heart far off |

A journey video (`weekly/2026-12-19-world.json`) ends on a map: `python3 tools/promo/world_map.py <date> <frames dir>`
after `shoot` draws the json's `map` scene, the land from above (`tools/map.gd`) with the way from `home` through every
scene's spot (read from the shots' logs) drawn over the clip, and prints the way walked to each scene for the badges.
