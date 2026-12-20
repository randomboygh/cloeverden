# Voxel man from four sprite views (look-dev, not in the game)

A voxel figure built from the four views of a chibi sprite (`ref/chibi-four-views.gif`, the user's picture),
lit and shaded so that its renders look like the views. The plan and the state: the library's
`planning/voxel-man.md`. The camera is tilted as the sprite is drawn: a pixel row shows `y - K z` with
`K = 0.5` (the tops foreshortened by half; the game's own camera, `K = 1`, does not fit the drawing).

- `shape.py`: the figure as rounded parts (head, ears, torso, arms, legs: superellipsoids), voxelized, fitted to
  the four silhouettes (and kept free of voxel-corner nubs between the views). `shape.json` is the kept fit.
- `jfit.py`: one eye on each side of the head, two voxels (white, dark) on the head's diagonal facet that both the front and the side view see (`EYE_Y`, `CUT_Y`, `EXTRA` pick its rows); each voxel's material (skin by the head's or the body's tone steps, eye white, eye dark, line) and its
  normal (a normal map) fitted at once to the views' pixels; the light searched in front, left, high; the
  outline class (dark or light outline beside it) by votes. `fit.py` + `nfit.py`: the older fit (visual hull).
- `lookdev.py`: the prototype renderer = the Godot shaders: exact pixel lines against the voxels' cubes, the
  light through each voxel's normal, the tone steps, the silhouette's clean-up (`clean`) and the outline.
- `export.py` writes `voxel_man.json` for `tools/voxel_man_view.gd` (the Godot view: a spatial shader for the
  voxels, a canvas shader for the outline and the palette); `compare.py` checks Godot against the prototype,
  `godot_gif.py` makes the turning GIF and the sheet from Godot's pictures. `sheet.py`, `diff.py`, `spin.py`:
  the prototype's sheet, text diff and GIF. `hull_first_try.py`, `man_shot.gd`: the first try.

```
cd tools/art/voxel_man
export OUT=/tmp/voxel_man K=0.5
python3 jfit.py && python3 export.py          # shape.py first only to fit the parts again
cd ../../.. && xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/voxel_man_view.gd -- \
    /tmp/voxel_man/voxel_man.json /tmp/voxel_man/godot 36
cd tools/art/voxel_man && python3 compare.py /tmp/voxel_man/godot 0 90 180 -90 && \
    python3 godot_gif.py /tmp/voxel_man/godot /tmp/voxel_man/turn.gif /tmp/voxel_man/views.png
```
