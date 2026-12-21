extends RefCounted
## How the discovered places (Knowledge.places, see Places) look on the maps (backlog 2к
## item 5): on the whole map a round light plate outlined dark with the place's picture
## drawn dark on it and a stem to the spot, the place's name under it from the markers' name
## zoom (Minimap.draw_places); on the minimap the picture alone, light outlined dark. A
## player's own markers are pins of a colour: these stand apart by their light plate.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Markers := preload("res://src/client/game/markers.gd")

## The pictures of the places, by the id a FEATURES entry or a biome's `landmark` names:
## "#" a pixel, at most 7 by 7.
const PICTURES := {
	"grotto": ["...#...", "..###..", ".#####.", "##...##", "#.....#", "#.....#"],
	"sinkhole": ["..###..", ".#...#.", "#.....#", "#..#..#", "#.....#", ".#...#.", "..###.."],
	"spring": ["...#...", "..###..", "..###..", ".......", ".#####.", "#.....#", ".#####."],
	"island": ["...#...", "..###..", "...#...", ".#####.", "#######", ".......", "#.#.#.#"],
	"oasis": [".##.##.", "#..#..#", "...#...", "...#...", "...#...", ".#####.", "#######"],
	"volcano": ["..#.#..", "...#...", ".......", "..#.#..", ".##.##.", "#######", "#######"],
	"crystal": [".#####.", "##.#.##", "#######", ".#####.", "..###..", "...#..."],
	"lava": ["...#...", "..##...", "..###..", ".#####.", ".##.##.", "..###.."],
	"mushroom": ["..###..", ".#####.", "#######", "...#...", "...#...", "..###.."],
	"flooded": ["..###..", ".#####.", "##...##", "#.....#", "#.#.#.#", ".#.#.#."],
	"glacier": ["...#...", "..###..", ".##.##.", "##...#.", "#.#...#", ".#.#.#.", "#######"],
	"salt": ["...#...", "..#.#..", "...#...", ".......", "#######", "#.#.#.#", "#######"],
	"red_rocks": [".###...", ".###...", ".###.##", "####.##", "#######", "#######"],
}
## The plate, the picture on it, and the minimap's picture.
const PLATE := Color("#efe2bf")
const FACE := Color("#4a3424")

static var _images := {}


## The pin of a place with picture `picture` on the whole map: on its light plate, or on a
## plate of marker colour `color` (Markers.COLORS) the player gave it; `lit` outlines it in
## the accent (its window is open). The tip of the stem, the bottom middle pixel, is the spot.
static func pin_image(picture: String, color := -1, lit := false) -> Texture2D:
	var key := "pin %s %d %s" % [picture, color, lit]
	if not _images.has(key):
		var plate: Color = PLATE if color < 0 else Markers.COLORS[color][1]
		var face := FACE if color < 0 else (Color.WHITE if plate.get_luminance() < 0.55 else UiStyle.DARK_INK)
		_images[key] = Markers.plate_image(PICTURES.get(picture, []), plate, face, lit)
	return _images[key]


## The picture of a place on the minimap: light, or of the colour given, outlined dark.
static func dot_image(picture: String, color := -1) -> Texture2D:
	var key := "dot %s %d" % [picture, color]
	if not _images.has(key):
		_images[key] = Markers.outlined_image(PICTURES.get(picture, []), PLATE if color < 0 else Markers.COLORS[color][1])
	return _images[key]


## The places of `knowledge` (Knowledge.places) the player has not hidden (`markers`, may be
## null), [kind, x, z] each.
static func shown(knowledge, markers) -> Array:
	if knowledge == null:
		return []
	var out := []
	for p: Array in knowledge.places:
		if markers == null or not markers.is_hidden(p):
			out.append(p)
	return out
