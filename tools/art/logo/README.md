# The logo and the icon

Everything is made out of [config.json](config.json): SVG first, every PNG from the SVG. Python 3:

```
pip install resvg_py fonttools brotli pillow
python3 tools/art/logo/make_logo.py            # the game's own: logo.svg, icon.svg here, assets/ui/logo*.png, src/client/ui/menu/logo_places.gd
python3 tools/art/make_splash.py; python3 tools/art/make_icon.py   # the splash, every icon and the link's card, out of the same parts
python3 tools/art/logo/make_logo.py <folder> [--set brandName="MY GAME"] [--set clover.size=87] [--config other.json]
```

Run all three after a change of `config.json`; the videos (`tools/promo`) take the logo from here at each build. The README's
`docs/media/key-art.png` is a picture of `make_promo.py`.

With a folder it writes there `logo.svg` with PNGs at 1x, 2x and 4x, the variations (`logo-no-flowers`, `logo-no-clover`, `logo-plain-board`), `icon.svg` and
`icon-dark.svg` with PNGs of 16 to 512, and `preview.png`. Nothing of the game is changed by that. The name there is `brandName` of the config; the game's own files take it from `project.godot`.

- `parts.py`: the parts, each on its own: `clover`, `flower`, `leaf`, `sign`, `typography`. The logo and the icon call the same `clover`
  (the sign's is turned by `clover.turn`); its shape is a rule, so any size is drawn on its own pixels. The icons of 16 and 48 have
  such drawings of their own (`icon-grid16.svg`, ...), the others are the one of 32 enlarged.
- `grid.py`: the pixels and their way into SVG as whole-number rectangles.
- `card_ground.png`: a still of the game (the shot `link-card`) behind the logo on the link's card and behind the clover of the
  account's picture (`make_icon.py --avatar <file>`).
- `make_logo.py`: puts the parts together, exports, draws the preview.

What the numbers of `config.json` do, in logical pixels:

| Setting | Does |
|---|---|
| `brandName` | the name; nothing else is redrawn |
| `palette` | every colour, taken from the user's reference (library `cloeverden-builds/general/logo/references/`) |
| `typography.fonts` | the fonts by turns: the first that has every letter of the name; `grid` is a font's own cells, sizes go by it, so letters are never stretched |
| `typography.fontSize`, `minFontSize` | the largest letters allowed; under the smallest ones the board grows instead |
| `typography.colors`, `steps` | the bands of the letters from the top and where, in parts of their height, the next begins |
| `typography.letterSpacing`, `outlineWidth`, `shadowOffset`, `align`, `verticalAlign` | the name's look and place |
| `clover.size`, `leafScale`, `turn`, `overlap` | the clover's width, its leaves' size, its turn in degrees, how much of it lies over the board |
| `decorations.compact` | without the leaves left of the clover: a narrower logo for narrow pictures (`picture_for`) |
| `decorations.density` | the share of flowers and leaves kept |
| `woodenSign.width`, `height`, `paddingLeft`, `paddingRight`, `textureDensity` | the board, the room at the name's sides, the share of grain |
| `icon.showFlower`, `background` | the flower on the icon, a colour of the palette behind it |

The name in the SVG is live `<text>`, its font, Press Start 2P (SIL OFL 1.1, `assets/fonts/`), is inside the file.
