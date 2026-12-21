#!/usr/bin/env python3
"""The closing map of a journey video (tools/promo/weekly/2026-12-19-world.json): the land from above as the
generator lays it out (tools/map.gd, a pixel every `step` cells, coloured by biome), the way from home through
every scene's spot drawn on it over the clip, a dot a scene. The spots are where the shots stood the player
(the `player at` line of each shot's log in the frames dir), so the map is the world the scenes were shot in.

    python3 tools/promo/world_map.py <date> <frames dir>   the frames <shot>-bNNN.png of the json's `map` scene

It also prints the way walked to each scene, for the scenes' badges. The json's `map`: `shot` (the scene that
shows it), `seconds`, `step` (cells a map pixel: close up a map pixel is a screen pixel), `far` (cells a screen
pixel once the camera has drawn back to the whole way), `home` [x, z] (where the way starts; the first scene's spot when
left out), `world` (the map.gd settings, "relief=1,climate=1,..."), `draw` [from, to] (the seconds the way is drawn over;
the camera follows its end with `lag`, a share of the way a frame), `out` [from, to] (the seconds the camera draws back
over)."""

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
ROUTE = (255, 226, 160)  # the way walked on the list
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
    # The land: a square a pixel every `step` cells, a little taller than the whole way's view (`far`: cells a
    # screen pixel when the camera has drawn back), centred on the way.
    step, far = m["step"], m["far"]
    xs, zs = [p[0] for p in way], [p[1] for p in way]
    cx, cz = int((min(xs) + max(xs)) / 2), int((min(zs) + max(zs)) / 2)
    # Taller than the view by the way's shift off the middle (`way_y`) both ways, so no edge shows drawn back.
    side = int(weekly.H * far / step * (1 + 2 * abs(m.get("way_y", 0.5) - 0.5))) + 8
    png = os.path.join(frames, "world-map-land.png")
    if not os.path.exists(png):
        subprocess.run(["timeout", "3600", os.environ.get("GODOT", "godot"), "--headless", "--path", promo.ROOT,
                        "--script", "res://tools/map.gd", "--", png, str(side * step), str(step),
                        str(m.get("seed", 20261018)), f"{cx},{cz}", m["world"], "shade"], check=True,
                        stdout=subprocess.DEVNULL)
    land = Image.open(png).convert("RGB")
    side = land.width

    def at(p):
        """A cell on the land picture."""
        return (p[0] - cx) / step + side / 2, (p[1] - cz) / step + side / 2

    pts = [at(p) for p in way]
    legs = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    length = sum(legs)
    fps = cfg["fps"]
    n = int(round(m["seconds"] * fps)) + 6
    draw0, draw1 = m.get("draw", [0.3, 6.0])
    out0, out1 = m.get("out", [5.0, 7.5])
    lag = m.get("lag", 0.1)
    # Close: a land pixel a screen pixel. Far: the whole land's height on the screen, centred on the way.
    near_w, far_w = weekly.W, weekly.W * far / step
    cam = pts[0]
    # The list over the map: a line a place, in two columns, each coming in as the way reaches its dot.
    names = [s.get("place", s["title"]) for s in cfg["scenes"] if s["shot"] != m["shot"]]
    if "home" in m:
        names = [m.get("home_name", "Home")] + names
    marks = [0.0]
    for leg in legs:
        marks.append(marks[-1] + leg)
    # A line a place, like a chat's messages: the place's name big and white, the way walked small after it.
    tags = []
    for nm, d in zip(names, [0.0] + walked if "home" in m else walked):
        name = promo.text_layer(nm, m.get("name_scale", 5))
        far_tag = promo.text_layer(f"{d / 2000:.1f} km", m.get("list_scale", 3), ROUTE)
        tag = Image.new("RGBA", (name.width + 20 + far_tag.width, name.height), (0, 0, 0, 0))
        tag.alpha_composite(name, (0, 0))
        tag.alpha_composite(far_tag, (name.width + 20, name.height - far_tag.height))
        tags.append(tag)
    tag_h = max(t.height for t in tags) + m.get("list_gap", 10)
    shrink, fade = m.get("shrink", 0.85), m.get("fade", 0.8)
    least, faint = m.get("least", 0.4), m.get("faint", 0.2)
    # The newest row stands at `list_y` of the height.
    list_bottom = int(weekly.H * m.get("list_y", 0.3))
    # How far up, in rows of the full height, a row `u` rows up stands: the rows under it shrink as they go.
    knee = math.log(least) / math.log(shrink)

    def lift(u):
        if u <= knee:
            return (1.0 - shrink ** u) / -math.log(shrink)
        return (1.0 - least) / -math.log(shrink) + (u - knee) * least

    came = [None] * len(pts)
    shade_top = None
    for f in range(n):
        t = f / fps
        k = smooth((t - draw0) / (draw1 - draw0))
        reach = k * length
        line, gone, head = [pts[0]], 0.0, pts[0]
        for i, leg in enumerate(legs):
            if gone + leg <= reach:
                line.append(pts[i + 1])
                gone += leg
                head = pts[i + 1]
            else:
                u = (reach - gone) / leg if leg else 0.0
                a, b = pts[i], pts[i + 1]
                head = (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)
                line.append(head)
                break
        # The camera follows the line's end with a lag (eased toward it a share `lag` of the way a frame),
        # then draws back to the whole way.
        cam = (cam[0] + (head[0] - cam[0]) * lag, cam[1] + (head[1] - cam[1]) * lag)
        o = smooth((t - out0) / (out1 - out0))
        w = near_w + (far_w - near_w) * o
        h = w * weekly.H / weekly.W
        # Drawn back, the way stands at `way_y` of the height, under the list.
        whole = (side / 2, side / 2 - (m.get("way_y", 0.5) - 0.5) * h)
        c = (cam[0] + (whole[0] - cam[0]) * o, cam[1] + (whole[1] - cam[1]) * o)
        if o == 0.0:
            # Close up the land's pixels stay whole: the camera on whole pixels.
            c = (round(c[0]), round(c[1]))
        box = (c[0] - w / 2, c[1] - h / 2, c[0] + w / 2, c[1] + h / 2)
        img = land.transform((weekly.W, weekly.H), Image.EXTENT, box, Image.BILINEAR)
        d = ImageDraw.Draw(img)
        s = weekly.W / w

        def scr(q):
            return (q[0] - box[0]) * s, (q[1] - box[1]) * s

        # A wide dashed line: dashes `dash` land pixels long with gaps `gap` between, counted from the way's start
        # (they keep their places on the land as the camera moves), each ringed dark.
        dash, gap = m.get("dash", [26, 16])
        pieces, run = [], 0.0
        for a, b in zip(line, line[1:]):
            leg = math.dist(a, b)
            u = 0.0
            while u < leg:
                phase = run % (dash + gap)
                left = (dash - phase) if phase < dash else (dash + gap - phase)
                v = min(leg, u + left)
                if phase < dash:
                    pieces.append((a[0] + (b[0] - a[0]) * u / leg, a[1] + (b[1] - a[1]) * u / leg,
                                   a[0] + (b[0] - a[0]) * v / leg, a[1] + (b[1] - a[1]) * v / leg))
                run += v - u
                u = v
        wide = m.get("width", 12)
        for colour, width in ((EDGE, wide + 6), ((255, 255, 255), wide)):
            for x0, y0, x1, y1 in pieces:
                p0, p1 = scr((x0, y0)), scr((x1, y1))
                d.line([p0, p1], fill=colour, width=width)
                for q in (p0, p1):
                    d.ellipse((q[0] - width / 2, q[1] - width / 2, q[0] + width / 2, q[1] + width / 2), fill=colour)
        gone = 0.0
        for i, q in enumerate(pts):
            if i and gone > reach + 1e-6:
                break
            x, y = scr(q)
            # A white mark ringed dark, the start's a little bigger.
            r = m.get("mark", 14) + (3 if i == 0 else 0)
            d.ellipse((x - r - 4, y - r - 4, x + r + 4, y + r + 4), fill=EDGE)
            d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255))
            if i < len(legs):
                gone += legs[i]
        img = img.convert("RGBA")
        if shade_top is None:
            # A dusk over the top of the map that the list reads against: dark at the top, gone under the list.
            bottom = list_bottom + tag_h + 60
            shade_top = Image.new("RGBA", (weekly.W, bottom), (12, 10, 18, 0))
            for y in range(bottom):
                ImageDraw.Draw(shade_top).line([(0, y), (weekly.W, y)], fill=(12, 10, 18, int(150 * (1 - y / bottom))))
        img.alpha_composite(shade_top)
        for i in range(len(tags)):
            if came[i] is None and marks[i] <= reach + 1e-6 and (i == 0 or reach > 0.0):
                came[i] = t
        for i, tag in enumerate(tags):
            if came[i] is None:
                continue
            # The newest comes in at the bottom, rising from under it and fading in, and pushes the older ones up
            # (smoothly); each row up stays, a share `fade` paler and `shrink` smaller than the one under it
            # (down to `least` of the size and `faint` of the light).
            a = smooth((t - came[i]) / 0.35)
            up = sum(smooth((t - came[j]) / 0.35) for j in range(i + 1, len(tags)) if came[j] is not None)
            size = max(least, shrink ** up)
            alpha = a * max(faint, fade ** up)
            y = list_bottom - lift(up) * tag_h + (1.0 - a) * tag_h * 0.7
            if size < 1.0:
                tag = tag.resize((max(1, round(tag.width * size)), max(1, round(tag.height * size))), Image.BILINEAR)
            if alpha < 1.0:
                tag = tag.copy()
                tag.putalpha(tag.getchannel("A").point(lambda v, k=alpha: int(v * k)))
            img.alpha_composite(tag, (int((weekly.W - tag.width) / 2), int(y + tag_h * (1.0 - size) / 2)))
        img.convert("RGB").save(os.path.join(frames, f"{m['shot']}-b{f + 1:03d}.png"))


def smooth(t: float) -> float:
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1], sys.argv[2])
