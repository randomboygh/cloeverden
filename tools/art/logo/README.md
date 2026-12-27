# The logo and the icon

Everything is made out of [config.json](config.json): SVG first, every PNG from the SVG. Python 3:

```
pip install resvg_py fonttools brotli pillow
python3 tools/art/logo/make_logo.py <folder> [--set brandName="MY GAME"] [--set clover.size=87] [--config other.json]
```

It writes `logo.svg` with PNGs at 1x, 2x and 4x, the variations (`logo-no-flowers`, `logo-no-clover`, `logo-plain-board`), `icon.svg` and
`icon-dark.svg` with PNGs of 16 to 512, and `preview.png`. Nothing of the game is changed by it.

- `parts.py`: the parts, each on its own: `clover`, `flower`, `vine`, `pair` (leaves), `sign`, `typography`. The logo and the icon call the
  same `clover`; its shape is a rule, so any size is drawn on its own pixels. Icons of 16, 32 and 48 have such drawings
  of their own (`icon-grid16.svg`, ...), the larger ones are the one of 64 enlarged.
- `grid.py`: the pixels and their way into SVG as whole-number rectangles.
- `make_logo.py`: puts the parts together, exports, draws the preview.

What the numbers of `config.json` do, in logical pixels:

| Setting | Does |
|---|---|
| `brandName` | the name; nothing else is redrawn |
| `palette` | every colour; tones between two of them are mixed in the code |
| `typography.fontSize`, `minFontSize` | the largest letters allowed; under the smallest ones the board grows instead. Sizes go by `fontGrid`, the font's own pixels, so letters are never stretched |
| `typography.letterSpacing`, `outlineWidth`, `shadowOffset`, `align`, `verticalAlign` | the name's look and place |
| `clover.size`, `leafScale`, `overlap` | the clover's width, its leaves' size, how much of it lies over the board |
| `decorations.density` | the share of flowers and leaves kept |
| `woodenSign.width`, `height`, `padding`, `textureDensity` | the board, the room at the name's sides, the share of grain marks |
| `icon.showFlower`, `background` | the flower on the icon, a colour of the palette behind it |

The font is Press Start 2P (SIL OFL 1.1, `assets/fonts/`): the name in the SVG is live `<text>`, the font is inside the file.
