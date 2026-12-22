extends RefCounted
## The steps some settings choose from that belong to big scripts, the interface, the map and the music: kept apart, as
## the settings are read before the main menu, whose scene loads none of those (src/client/start.gd).

## The interface size and the size of the touch controls, how each is used: HudLayout.
const UI_SIZES := [0.67, 0.83, 1.0, 1.33, 1.67]
const CONTROL_SIZES := [0.7, 0.85, 1.0, 1.2, 1.4]
## The sides of the map on screen, in UI pixels (Minimap).
const MAP_SIDES := [30, 76, 122]
## How often the music comes: minutes of quiet between two pieces (MusicMoments).
const MUSIC_GAPS := [12.0, 6.0, 3.0]
