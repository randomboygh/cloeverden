#!/usr/bin/env python3
"""Makes the biomes' pictures of the page «Start» of «New world» (content/biomes/<biome>/picture.png): their land shot in
the game at the spots of spots.json (shoot.gd), cropped to a tile's shape, taken down to its size and to 64 colours.

    python3 tools/art/biomes/pictures.py [--shots <dir>] [biome ...]

Needs Godot (GODOT=path), xvfb-run and Pillow. `--shots` keeps the shots in that folder and takes the ones there already.
A run of Godot shoots the spots of one world; two run at a time. For another spot of a biome change it in spots.json
(tools/start_check.gd --rows prints the starts of many worlds: x, z)."""

import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
HERE = "res://tools/art/biomes/"
# The tile's picture (StartPage.PICTURE).
SIZE = (104, 56)
COLOURS = 64


def shoot(out: str, biomes: list) -> None:
    """Shoots `biomes`, all of one world, to <out>/<biome>.png."""
    env = dict(os.environ, XDG_DATA_HOME=tempfile.mkdtemp())
    subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 480x270x24", os.environ.get("GODOT", "godot"), "--path", ROOT,
                    "--rendering-driver", "opengl3", "--resolution", "480x270", "--fixed-fps", "30",
                    "--script", HERE + "shoot.gd", "--", out, "--shots", HERE + "shoot.gd", *biomes],
                   env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600, check=True)


def picture(shot: str) -> Image.Image:
    img = Image.open(shot).convert("RGB")
    tall = round(SIZE[1] * img.width / SIZE[0])
    top = (img.height - tall) // 2
    img = img.crop((0, top, img.width, top + tall)).resize(SIZE, Image.LANCZOS)
    img = img.filter(ImageFilter.UnsharpMask(radius=1, percent=80, threshold=0))
    return img.quantize(COLOURS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)


def main() -> None:
    args = sys.argv[1:]
    out = tempfile.mkdtemp()
    if "--shots" in args:
        at = args.index("--shots")
        out = os.path.abspath(args[at + 1])
        del args[at:at + 2]
    with open(os.path.join(os.path.dirname(__file__), "spots.json"), encoding="utf-8") as f:
        spots = json.load(f)
    biomes = args or list(spots)
    worlds = {}
    for b in biomes:
        if not os.path.exists(f"{out}/{b}.png"):
            worlds.setdefault(spots[b][0], []).append(b)
    os.makedirs(out, exist_ok=True)
    with ThreadPoolExecutor(2) as pool:
        list(pool.map(lambda of: shoot(out, of), worlds.values()))
    for b in biomes:
        picture(f"{out}/{b}.png").save(f"{ROOT}/content/biomes/{b}/picture.png")
        print(f"content/biomes/{b}/picture.png")


if __name__ == "__main__":
    main()
