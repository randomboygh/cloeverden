# The state's panel

`make_vitals.py` holds the pictures of the panel in the top left corner (`src/client/ui/hud/vitals_panel.gd`) as rows of
letters and draws them, with its digits, into `assets/ui/state_panel.png`:

```
python3 tools/art/vitals/make_vitals.py
```

The first row is the pictures in cells of 18 px in the order of `VitalsPanel.PICTURES`, the second one the digits 0–9, 10 px each.
After it run `godot --headless --path . --import`.
