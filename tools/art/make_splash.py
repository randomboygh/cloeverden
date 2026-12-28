"""Draws assets/splash.png, the logo the browser shows while the game downloads and the
engine shows as it starts: the sign of tools/art/logo with the game's name (project.godot).
Needs what tools/art/logo/README.md names; run from the project folder:

    python3 tools/art/make_splash.py

The page's sky behind it and the progress bar are CSS in export_presets.cfg
(html/head_include).
"""

import os
import sys

from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/
import hand_art  # noqa: E402  (the pictures made by hand are left as they are)

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "logo"))
import make_logo  # noqa: E402

OUT = "assets/splash.png"
# The picture is wider and twice as tall as the logo, the logo in the middle: the engine shows
# its boot splash as large as fits the screen, the logo then takes this much less.
ROOM = (1.7, 2)
# Screen pixels a pixel of the logo: a scaled boot splash stays sharp.
ZOOM = 2


def main() -> None:
    logo = make_logo.picture(ZOOM)
    out = Image.new("RGBA", (int(logo.width * ROOM[0]) // 2 * 2, logo.height * ROOM[1]), (0, 0, 0, 0))
    out.alpha_composite(logo, ((out.width - logo.width) // 2, (out.height - logo.height) // 2))
    hand_art.save(out, OUT)
    print("saved %s, %dx%d" % (OUT, out.width, out.height))


if __name__ == "__main__":
    main()
