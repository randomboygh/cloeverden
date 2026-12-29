#!/usr/bin/env python3
"""Draws the voxel models (a row of 16x16 slices) of herbalism's teas: rosehip tea (content/plants/rosehip) and the
herbal blend (content/plants/herbal_tea), a clay cup like the other teas' (herbal_tea.cup). The salves, the balm and
the puffball powder are drawn by tools/art/voxels/voxel_art.gd, the icons by tools/art/make_icons.gd (icon_nature_art.gd).
Run from the repo:
    python3 tools/art/plants/herbalism.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", ".."))
import hand_art  # noqa: E402
import herbal_tea  # noqa: E402

PLANTS = os.path.join(HERE, "..", "..", "..", "content", "plants")


def save(img, bundle, name):
    path = os.path.join(PLANTS, bundle, "models", name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def main():
    save(herbal_tea.cup((178, 44, 36, 255), (236, 128, 96, 255)), "rosehip", "rosehip_tea")
    save(herbal_tea.cup((104, 124, 52, 255), (176, 196, 110, 255)), "herbal_tea", "herbal_blend")


if __name__ == "__main__":
    main()
