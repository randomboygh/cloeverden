# The skins of the whales

`python3 -I tools/art/whales/make_skins.py` (numpy, Pillow) paints `assets/whale_humpback.png` and `assets/whale_sperm.png`, 1024 by 1024,
which `src/client/view/models/whale_model.gd` lays over the bodies it builds. How a skin is laid out is told at the head of the script; the
knobs of the humpback's head come from `WhaleModel.KNOBS`. What whales do in the game: [docs/systems/whales.md](../../../docs/systems/whales.md).

Drawn as the game's other beasts are: a few flat tones in clusters, no dither and no soft shade. The light in steps, the outline and the glints are
`shaders/whale.gdshader`.

`python3 -I tools/art/whales/make_foam.py` makes `assets/whale_foam.png`, the tile of their froth (`shaders/whale_foam.gdshader`).
