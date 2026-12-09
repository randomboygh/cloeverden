# The game's presentation

`make_promo.py` makes the presentation from the game's own screenshots: the teaser (and its
variant with the camera turning), the screenshots, the key art and the GitHub page's looping GIFs, each
16:9 (1920×1080) and 9:16 (1080×1920) where it applies. What goes in is `promo.json`; the shots it
names are entries of `tools/shot/shots.gd` (`promo-*`). The finished media live in the project library
(`survivium-builds/general/presentation/`), not in the repository.

```
python3 tools/promo/make_promo.py shoot <frames dir>            # render every shot (Godot under xvfb), ~1.5 h
python3 tools/promo/make_promo.py build <frames dir> <out dir>   # assemble the videos and pictures, ~3 min
python3 tools/promo/make_promo.py teaser <frames dir> 16x9 <out.mp4> [teaser_turns]   # one part again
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
| `music` | the game's music theme (`tools/music_preview.gd`), where in it the teaser starts, its fades |
| `teaser` | the scenes in order: a clip shot and how many seconds of it show (the clip has a few frames more) |
| `titles` | the short titles over the scenes, each with its seconds on the teaser's clock |
| `end` | the end card from `from` seconds: the logo, `subtitle` (the slogan), `platforms`, an optional `link` |
| `teaser_turns` | the variant with the camera turning: its own `teaser`, `titles`, `end` and `crf` (`teaser-turns-*.mp4`) |
| `screenshots` | the still shots, in order (`screenshots/NN-name-kind.png`) |
| `key_art`, `key_art_player` | the key art's shot; where the player stands in it, a share of its height from the top (the shot is rendered taller and its top cut out, so what stands north of the player shows under the title) |
| `loops`, `loop_fps` | the GIF loops' clip shots (960×540) and their frame rate; each GIF's end fades into its start |

## Shot keys the presentation uses

| Key | What it does |
|---|---|
| `frames_every` N, `frames_ms` 0 | N frames, one a frame of game time (the clips) |
| `settle` | the land round the view built at once before the picture and the frames |
| `pan` [x, z] | the camera glides that many cells (x east, z south) over the frames, the player in the middle halfway |
| `spin` degrees, `spin_step` degrees a frame | the camera turned that far round and turning on a step a frame (the culling boxes fitted from there) |
| `spin_ease` N | the turn slows from frame N to a stop at the last frame (the closing scene, under the end card) |
| `strikes` [frames] | a lightning flash and bolt at those frames |
| `no_leaves` | no leaves blowing over the view |
| `cabin` | a modest log cabin at a forest's edge, a lantern by its door, the player before it |
| `edge` | the player at a forest's edge: open ground, the trees behind |
| `plant` [[species, x, z]] | trees grown that many cells off the player on the ground found (no flattened clearing) |
| `tree_of`, `grove_of` | the densest natural stand of a tree, a grove of a plant |
| `find` + `find_margin` | a meadow, a lawn or a field of ears, the same cover that many cells round |
| `wear` | the player dressed (the shot waits for the dressed figure to be drawn) |
