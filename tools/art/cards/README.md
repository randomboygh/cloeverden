# The drawings of the collectible cards

What the game does with them: [docs/systems/cards.md](../../../docs/systems/cards.md). Python 3 with numpy, scipy and Pillow; the scenes
are filmed by the game itself.

| Command | Makes |
|---|---|
| `python3 tools/art/cards/make_cards.py frames` | `assets/ui/card_frame_*.png`, `assets/ui/card_palette.png` |
| `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 480x420 --audio-driver Dummy --script res://tools/art/cards/shot_depth.gd -- <shots> --shots res://tools/art/cards/shots.gd <scene> …` | the shots of the scenes named into the folder `<shots>` (about a minute a scene) |
| `python3 tools/art/cards/make_cards.py pictures <shots> [card …]` | `content/core/cards/<card>.png` of every card whose shot is there |
| `python3 tools/art/cards/make_cards.py things <shots> [card …]` | `<bundle>/cards/<card>.png` of the things of the collections, before the scenes of the shots |
| `python3 tools/art/cards/make_cards.py fits [card …]` | nothing: tells how each of them goes whole into the frames' windows, for `things.py` `FITS` |
| `python3 tools/art/cards/make_cards.py minis` | the `mini` of each card in every `data/cards.yaml` of `content/` |

After the pictures: `godot --headless --path . --import`.

- `kit.py` — the canvas of 224×312 (the card is 192×272 of it) and `ROOM`, 12 more at its left and right for the tips of the
  gem's crystals (what reaches the picture's edge would be cut off there: `album_test` looks for it), the materials' tones of
  each shelf of the album, the shapes and the emblems the frames are put together of. A frame is a heightfield: each pixel has
  its normal, tone, material, foil and height.
- `frames.py` — sketch, copper, silver, gold; `gem.py` — the gem. Each draws itself for a shelf; what differs between the shelves
  must lie in the box of its sign (`SIGNS_AT`), so a grade's frame is one picture for all of them, the collections and the sign of the hunt (`Cards.SIGNS`) too.
- `shots.gd` — the scenes, in the keys of `tools/shot.gd` (`docs/systems/testing.md`), with `hero`: what is taken away for a second
  shot, so the thing in front of the scene stands out of the window and there is something behind it.
- `shot_depth.gd` — the shot tool that also writes the picture before the grade and the depth; `hall` sets the beasts, the lamps and
  the home of one of them in the hall of a cave.
- `looks.py` — which spot of which shot each card shows, how many of the card's pixels a pixel of the shot takes (1, 2, or 4 for a tiny
  beast), what is laid over it.
- `pictures.py` — cuts a card's picture: the scene, what is behind the thing that stands out, the heights, the sketch; the rain, snow,
  sand and lightning of the weather cards, the fish of the fishing ones and the finds and dishes (their own icons, four times as
  large, lying on the land of the shot) are put in here.
- `things.py` — what each card of the collections shows: the thing, the scene behind it, what lies beside it, how large and how turned
  it stands (`FITS`). `insects.py`, `fishes.py`, `trophies.py`, `finds.py` draw the things and `props.py` what is beside them, as reliefs put together of
  pieces by `model.py`: each a mask with its height, colours and gloss. `fits.py` finds the largest a thing may be with none of it cut
  off by the window of a copper, silver or gold frame.

A new card: its record in `content/core/data/cards.yaml` with its texts in `lang/en.yaml` and `ru.yaml`, a scene in `shots.gd`, a line in
`looks.py`, then the commands above. A mod's card needs none of it: a plain PNG of 184×220 beside its record will do.
