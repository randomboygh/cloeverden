#!/usr/bin/env python3
"""The closing map of a journey video (tools/promo/weekly/2026-12-19-world.json): the land from above as the
generator lays it out (tools/map.gd, a pixel every `step` cells, coloured by biome), the way from home through
every scene's spot drawn on it over the clip, a dot a scene. The spots are where the shots stood the player
(the `player at` line of each shot's log in the frames dir), so the map is the world the scenes were shot in.

    python3 tools/promo/world_map.py <date> <frames dir>   the frames <shot>-bNNN.png of the json's `map` scene

It also prints the way walked to each scene, for the scenes' badges. The json's `map`: `shot` (the scene that
shows it), `seconds`, `cells` (the side of the land shown), `step` (cells a map pixel), `home` [x, z] (where the
way starts; the first scene's spot when left out), `world` (the map.gd settings, "relief=1,climate=1,..."), `draw` (the share of the clip the way takes
to draw)."""

import json
import math
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_promo as promo  # noqa: E402
import make_weekly as weekly  # noqa: E402

# Cells a world unit (WorldData.CELL is half a unit).
CELLS_PER_UNIT = 2
ROUTE = (255, 226, 160)
EDGE = (40, 30, 24)


def spot(frames: str, shot: str) -> tuple:
    """The cell a shot stood the player on, from its log."""
    with open(os.path.join(frames, f"godot-{shot}.log"), encoding="utf-8", errors="replace") as f:
        found = re.findall(r"player at \((-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\)", f.read())
    if not found:
        raise SystemExit(f"no 'player at' in the log of {shot}")
    x, _, z = (float(v) for v in found[-1])
    return x * CELLS_PER_UNIT, z * CELLS_PER_UNIT


def main(date: str, frames: str) -> None:
    cfg = weekly.load(date)
    m = cfg["map"]
    shots = [s["shot"] for s in cfg["scenes"] if s["shot"] != m["shot"]]
    # The way starts at `home`, or at the first scene's spot (its badge 0 km).
    way = ([tuple(m["home"])] if "home" in m else []) + [spot(frames, s) for s in shots]
    walked, total = [] if "home" in m else [0.0], 0.0
    for a, b in zip(way, way[1:]):
        total += math.dist(a, b)
        walked.append(total)
    for s, d in zip(shots, walked):
        # A cell is half a metre.
        print(f"{s}: {d / 2000:.1f} km")
    cells, step = m["cells"], m["step"]
    xs, zs = [p[0] for p in way], [p[1] for p in way]
    cx, cz = int((min(xs) + max(xs)) / 2), int((min(zs) + max(zs)) / 2)
    png = os.path.join(frames, "world-map-land.png")
    if not os.path.exists(png):
        subprocess.run(["timeout", "900", os.environ.get("GODOT", "godot"), "--headless", "--path", promo.ROOT,
                        "--script", "res://tools/map.gd", "--", png, str(cells), str(step), str(m.get("seed", 20261018)),
                        f"{cx},{cz}", m["world"]], check=True, stdout=subprocess.DEVNULL)
    land = Image.open(png).convert("RGB")
    side = land.width
    scale = weekly.W // side
    land = land.resize((side * scale, side * scale), Image.NEAREST)
    # Low on the screen: the caption and the end card's logo stand over it.
    top = weekly.H - land.height - int(weekly.H * 0.07)
    left = (weekly.W - land.width) // 2

    def px(p):
        return left + ((p[0] - cx) / step + side / 2) * scale, top + ((p[1] - cz) / step + side / 2) * scale

    pts = [px(p) for p in way]
    legs = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    length = sum(legs)
    n = int(round(m["seconds"] * cfg["fps"])) + 6
    base = Image.new("RGB", (weekly.W, weekly.H), (12, 10, 18))
    base.paste(land, (left, top))
    for f in range(n):
        # The way drawn from 0.3 s on, easing in and out (smoothstep), done at `draw` of the clip.
        t = min(1.0, max(0.0, (f / cfg["fps"] - 0.3) / (m["seconds"] * m.get("draw", 0.6) - 0.3)))
        k = t * t * (3 - 2 * t)
        img = base.copy()
        d = ImageDraw.Draw(img)
        reach = k * length
        line, gone = [pts[0]], 0.0
        for i, leg in enumerate(legs):
            if gone + leg <= reach:
                line.append(pts[i + 1])
                gone += leg
            else:
                t = (reach - gone) / leg if leg else 0.0
                a, b = pts[i], pts[i + 1]
                line.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
                break
        if len(line) > 1:
            d.line(line, fill=EDGE, width=12, joint="curve")
            d.line(line, fill=ROUTE, width=6, joint="curve")
        gone = 0.0
        for i, p in enumerate(pts):
            if i and gone > reach + 1e-6:
                break
            r = 9 if i == 0 else 6
            d.ellipse((p[0] - r - 2, p[1] - r - 2, p[0] + r + 2, p[1] + r + 2), fill=EDGE)
            d.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=(255, 255, 255) if i == 0 else ROUTE)
            if i < len(legs):
                gone += legs[i]
        img.save(os.path.join(frames, f"{m['shot']}-b{f + 1:03d}.png"))


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1], sys.argv[2])
