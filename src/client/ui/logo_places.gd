extends RefCounted
## Where the parts of the main menu's logo (assets/ui/logo.png) are, in its own pixels. Written by
## tools/art/logo/make_logo.py together with the picture, never by hand.

const SIZE := Vector2(363, 62)
## The board, on which the sparrow walks and whose end wears the New Year hat.
const BOARD := Rect2(63, 14, 275, 38)
## The letters, over which the glint goes.
const LETTERS := Rect2(75, 21, 237, 21)
## The room round the logo in assets/ui/logo_glow.png, the letters' light.
const GLOW_PAD := 16
