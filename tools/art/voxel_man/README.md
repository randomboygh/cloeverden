# Voxel man from four sprite views (look-dev, unfinished)

A voxel figure built from the four views of a chibi sprite (`ref/chibi-four-views.gif`, the user's picture),
lit and shaded so that its renders look like the views. Not in the game yet: the prototype renderer is
Python (numpy, Pillow); the Godot shader is the next step. The plan and the state: the library's
`planning/voxel-man.md`.

- `lookdev.py`: the views, the visual hull (rounded), smoothed normals, openness (AO), the renderer
  (first voxel at each pixel centre, any turn), the light and tone steps per material (head s m b l h, body
  s n b), the outline (background beside the figure, 4 ways; O where a neighbour voxel is of the dark class).
- `fit.py` (`BASIC=1` for the run kept): the light, the steps, the outline classes and the flat voxels (eyes,
  lines). `nfit.py`: per-voxel normals fitted to the views' tones. `sheet.py <png>`, `diff.py`, `spin.py <gif>`.
  Output to `$OUT` (default `/tmp/voxel_man`): `fit.json`, `model.npz`, `nrm.npy`.
- `hull_first_try.py`: the first try, every voxel coloured by the view that sees it (no light).
- `man_shot.gd`: a model PNG set beside the player in the game (`extends tools/shot.gd`), for a look in the world.

```
cd tools/art/voxel_man && BASIC=1 python3 fit.py && BASIC=1 python3 nfit.py && python3 sheet.py /tmp/voxel_man/sheet.png
```
