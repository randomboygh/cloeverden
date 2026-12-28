#!/usr/bin/env python3
"""Draws the flowers of the steppe in bloom (backlog 2х item 5): the ground plants' sprites (8x24 a frame, two or three
frames each, in content/biomes/steppe/sprites/plants/) of its three blooms, one of them a year in turn (user's pick
2026-12-22): wild tulips (red, yellow, white, pink); poppies with blue flax and daisies; feather grass with steppe sage
and yellow adonis; and the four stages of the garden tulips grown of the wild ones' bulbs (sown_tulip_*). Run from the repo:
    python3 tools/art/plants/steppe_bloom.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402
import hand_art  # noqa: E402
from PIL import Image  # noqa: E402

STEPPE = os.path.join(TOOLS, "..", "content", "biomes", "steppe", "sprites", "plants")

BASE = {
    "s": (104, 138, 66, 255),    # stem
    "d": (72, 106, 56, 255),     # leaf in shade
    "l": (100, 142, 72, 255),    # leaf
    "L": (142, 178, 92, 255),  # its lit side
}
TULIP = {
    "red":    {"a": (150, 30, 40, 255), "b": (198, 44, 44, 255), "c": (228, 88, 66, 255), "h": (238, 176, 70, 255)},
    "yellow": {"a": (196, 134, 38, 255), "b": (226, 178, 56, 255), "c": (240, 208, 104, 255), "h": (214, 122, 40, 255)},
    "white":  {"a": (200, 182, 178, 255), "b": (232, 224, 212, 255), "c": (248, 244, 232, 255), "h": (238, 200, 104, 255)},
    "pink":   {"a": (180, 80, 116, 255), "b": (216, 118, 148, 255), "c": (238, 168, 182, 255), "h": (244, 214, 140, 255)},
}
TULIPS = [
    # two, one tall, one short
    art.low("..b.c...", "..bbc...", "..abb...", "...s.b.c", "...s.bbc", "..Ls.abb", ".lLs..s.", ".ldsL.s.", "..dslLs.", "..dsld.."),
    # three in a bunch
    art.low("....b.c.", "....bbc.", "b.c.abb.", "bbc..s..", "abb..s..", ".s.L.s..", ".sLl.sL.", ".sld.sl.", ".sld.sd.", "..d..d.."),
    # one open and one bud
    art.low(".b..c...", ".bbbc...", ".abhb...", "..ab....", "..s...b.", "..s...b.", "L.s..Ls.", "lLs..ls.", ".ls.Lds.", ".ds.ld.."),
]
# A garden tulip grown of a bulb (the crops sown_tulip_*): a sprout, leaves, a bud, the open flowers.
SOWN_TULIP = [
    art.low("...L....", "..lL.L..", "..ldld.."),
    art.low("...L....", ".L.l.L..", ".lLl.lL.", ".ldlLdl.", "..dsld..", "..dsd..."),
    art.low("...b....", "..abc...", "..abb...", "...s....", "...s..L.", ".L.s.lL.", ".lLs.l..", "..lsLd..", "..dsld..", "..dsd..."),
    art.low("....b.c.", "....bbc.", "b.c.abb.", "bbc..s..", "abb..s..", ".s.L.sL.", ".sLl.sl.", ".sldLsd.", ".sldlsd.", "..ddsd.."),
]
POPPY = {"a": (154, 30, 32, 255), "b": (206, 48, 38, 255), "c": (234, 92, 62, 255), "k": (58, 28, 38, 255)}
POPPIES = [
    art.low("..bcc...", ".bbkbc..", "..aab...", "...s....", "...s.bb.", "..s.bkcb", "..s..ab.", "..sL.s..", ".Lsl.s..", "..ds.sL.", "..dsds.."),
    art.low(".....bc.", "....bkbc", ".bc..ab.", "bkbc..s.", ".ab...s.", "..s..s..", "..s..sL.", ".Ls.Ls..", "..sL.s..", "..ds.d.."),
    art.low("...bcc..", "..bbkcb.", "...abb..", "....s...", "....s.L.", ".b..s.s.", ".a..sls.", ".s.Ls...", ".sL.s...", "..sds..."),
]
FLAX = {"a": (72, 90, 174, 255), "b": (102, 130, 212, 255), "c": (152, 176, 234, 255), "k": (232, 218, 160, 255)}
FLAXES = [
    art.low(".b....b.", "bkc..bkc", ".a....a.", ".s..b.s.", ".s.bkcs.", "..s.a.s.", "..s.ss..", "..sLs...", "...ss..."),
    art.low("....b...", ".b.bkc..", "bkc.a...", ".a..s.b.", ".s..sbkc", "..s.s.a.", "..sLs.s.", "...ss.s.", "...s.s.."),
]
DAISY = {"b": (236, 238, 232, 255), "a": (188, 196, 196, 255), "k": (246, 200, 60, 255), "c": (255, 255, 252, 255)}
DAISIES = [
    art.low(".cb.....", "bkkb.cb.", ".ab.bkkb", ".s...ab.", ".s...s..", "..s.Ls..", ".Ls.s...", "..dss..."),
    art.low("....cb..", "...bkkb.", ".cb.ab..", "bkkb.s..", ".ab..s..", "..s.s...", "..sLs.L.", "...ssd.."),
]
SAGE = {"a": (88, 62, 140, 255), "b": (120, 90, 180, 255), "c": (158, 130, 212, 255), "k": (98, 70, 108, 255)}
SAGES = [
    art.low("..c.....", "..b...c.", ".bc...b.", ".ab..bc.", ".bc.c.b.", ".ab.b.a.", "..kbc.k.", "..s.ab.s", "L.s.b.s.", "lLs.k.sL", ".dslsLsl", "..dsssd."),
    art.low(".....c..", ".....b..", ".c..bc..", ".b..ab..", "bc..bc.c", "ab..ab.b", "bc...k.b", ".k...s.a", ".s.L.s.k", ".sLl.sLs", "..sdlsds", "..dsssd."),
]
FEATHER = {"a": (134, 136, 86, 255), "b": (168, 166, 118, 255), "c": (198, 194, 154, 255), "k": (112, 124, 66, 255)}
FEATHERS = [
    art.low(".....cc.", "...ccb..", "..cb...c", "..b...cb", ".cb..cb.", ".b...b..", ".b..cb..", ".a..b...", ".a.cb...", ".aab.k..", "..aa.k..", ".k.ak...", "..kakk.."),
    art.low("...ccc..", "..cb....", ".cb...cc", ".b...cb.", "cb..cb..", "b...b...", "b..cb...", "a..b..k.", ".a.b.k..", ".aab.k..", ".k.aak..", "..kakk.."),
    art.low("......c.", "....ccb.", "...cb...", "..cb..cc", "..b..cb.", ".cb.cb..", ".b..b...", ".a.cb...", ".a.b..k.", "..aa.k..", "k..ak...", ".kkakk.."),
]
ADONIS = {"a": (200, 134, 28, 255), "b": (230, 184, 46, 255), "c": (244, 214, 104, 255), "k": (180, 104, 20, 255), "s": (76, 124, 54, 255), "l": (76, 124, 54, 255), "L": (124, 170, 78, 255), "d": (46, 88, 44, 255)}
ADONISES = [
    art.low("..c...c.", ".bkb.bkb", "..a.c.a.", "l.L.bk.L", ".lsLa.sl", "L.dls.d.", ".ldsdlL.", "..ddld.."),
    art.low("...c....", "..bkb.c.", ".c.a.bkb", "bkb.L.a.", ".aLlsLs.", "L.sdsdlL", ".ldldl..", "..ddd..."),
]


def sprite(name, frames, shades):
    """`frames` (rows of letters) in the colours of BASE and `shades` side by side as <name>.png."""
    pal = dict(BASE)
    pal.update(shades)
    img = Image.new("RGBA", (8 * len(frames), 24), (0, 0, 0, 0))
    for f, rows in enumerate(frames):
        assert len(rows) == 24, (name, f)
        for y, row in enumerate(rows):
            assert len(row) == 8, (name, f, y, row)
            for x, ch in enumerate(row):
                if ch != ".":
                    img.putpixel((f * 8 + x, y), pal[ch])
    path = os.path.join(STEPPE, name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def main():
    for colour, shades in TULIP.items():
        sprite("tulip_" + colour, TULIPS, shades)
        sprite("sown_tulip_" + colour, SOWN_TULIP, shades)
    sprite("poppy", POPPIES, POPPY)
    sprite("steppe_flax", FLAXES, FLAX)
    sprite("daisy", DAISIES, DAISY)
    sprite("steppe_sage", SAGES, SAGE)
    sprite("feather_grass", FEATHERS, FEATHER)
    sprite("adonis", ADONISES, ADONIS)


if __name__ == "__main__":
    main()
