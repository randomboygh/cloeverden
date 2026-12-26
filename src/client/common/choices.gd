extends RefCounted
## The steps some settings choose from that belong to big scripts, the interface, the map, the music and the view: kept
## apart, as the settings are read before the main menu, whose scene loads none of those (src/client/start.gd).

## The interface size and the size of the touch controls, how each is used: HudLayout.
const UI_SIZES := [0.67, 0.83, 1.0, 1.33, 1.67]
const CONTROL_SIZES := [0.7, 0.85, 1.0, 1.2, 1.4]
## The sides of the map on screen, in UI pixels (Minimap).
const MAP_SIDES := [30, 76, 122]
## How often the music comes: minutes of quiet between two pieces (MusicMoments).
const MUSIC_GAPS := [12.0, 6.0, 3.0]
## The view in layers (CaveLayers; the test settings «Пещеры»): how many layers count as the first (below 0 the fade starts
## that many layers before the first, so the first is already thinner), over how many the rest fades out, how much of a
## first layer is drawn.
const LAYER_FIRSTS := [-4, -3, -2, -1, 0, 1, 2, 3, 4]
const LAYER_STRETCHES := [1, 2, 3, 4, 6, 8]
const LAYER_DENSITIES := [0.25, 0.5, 0.75, 1.0]
## Where the quarter that thins out starts, in levels from the player's feet.
const LAYER_LINES := [-10, -9, -8, -7, -6, -5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
## How many slices behind the player thin out too (the cut moved back that far): under a roof the slices behind them are a
## roof over the room's back, drawn over it.
const LAYER_BACKS := [0, 1, 2, 3, 4, 5, 6]
## How much darker each level below the player's feet gets in a cave under the cut of levels (and lighter each level above
## them), a share of the colour.
const DEPTH_STEPS := [0.04, 0.08, 0.12, 0.16, 0.2, 0.25]
