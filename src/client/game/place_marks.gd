extends RefCounted
## How the discovered places (Knowledge.places, see Places) look on the maps (backlog 2к
## item 5): on the whole map a round light plate outlined dark with the place's picture
## drawn dark on it and a stem to the spot, the place's name under it from the markers' name
## zoom (Minimap.draw_places); on the minimap the picture alone, light outlined dark. A
## player's own markers are pins of a colour: these stand apart by their light plate. A rare phenomenon
## that runs (Calendar: the steppe in bloom) has its `mark` the same way, on a plate of its own colour (LIVE),
## on each land known that it comes to (running), while it lasts. One that fell from the sky has a dashed ring instead,
## somewhere in which it lies, with its picture in the middle (circles).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")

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
	"bloom": [".#.#.#.", ".#####.", ".#####.", "..###..", "#..#..#", ".#.#.#.", "..###.."],
	"fish": ["..###.#", ".######", "#.####.", ".######", "..###.#"],
	"wolf_den": ["#.....#", "##...##", "#######", "#.###.#", "#######", ".#####.", "..###.."],
	"fox_den": ["#.....#", "##...##", "#######", "##.#.##", ".#####.", "..###..", "...#..."],
	"hare_hole": [".#...#.", ".#...#.", ".##.##.", ".#####.", ".#.#.#.", ".#####.", "..###.."],
	"bear_den": ["##...##", "#######", ".#####.", "##.#.##", "#######", "##...##", ".#####."],
	"deer_lay": ["#.#.#.#", ".##.##.", "..#.#..", "..###..", "..###..", "..###..", "...#..."],
	"boar_bed": ["#.....#", "#######", "#.###.#", "#######", "#.....#", "##.#.##", ".#####."],
	"fennec_den": ["##...##", "##...##", "#######", "#.###.#", ".#####.", "..#.#..", "...#..."],
	"ostrich_nest": ["..#.#..", ".##.##.", ".##.##.", "...#...", "#.###.#", "##...##", ".#####."],
	"beaver_lodge": ["#..#..#", ".#.#.#.", "#######", "##.#.##", "#######", "##...##", "##...##"],
	"moose_lay": ["#.#.#.#", "#######", ".#####.", "..###..", "..###..", "..###..", "..###.."],
	"marmot_burrow": ["..###..", ".#####.", "##...##", "#.....#", "#.....#", "##...##", "#######"],
	"leopard_lay": ["#######", "#######", ".#...#.", ".......", ".#.#.#.", "#######", ".#####."],
	"pika_hay": ["...#...", "..###..", "..#.#..", ".##.##.", ".#.#.#.", "##.#.##", "#######"],
	"eagle_nest": [".#...#.", "..#.#..", "...#...", "#.....#", "##.#.##", "#######", ".#####."],
	"bat_guano": ["#.....#", "##...##", "#######", ".#####.", "..#.#..", ".......", "..###.."],
	"molehill": [".......", "..###..", ".#####.", ".#.#.#.", "#######", "#######", "......."],
	"spider_web": ["#..#..#", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "#..#..#"],
	"meteor": ["....#.#", "...#.#.", "..#.#.#", ".###.#.", "#####..", "#####..", ".###..."],
}
## The plate, the picture on it, and the minimap's picture.
const PLATE := Color("#efe2bf")
const FACE := Color("#4a3424")
## The plate of a rare phenomenon's mark, and its picture on the minimap.
const LIVE := Color("#f0a0b4")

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


## The pin of a rare phenomenon on the whole map and its picture on the minimap, as pin_image and dot_image.
static func live_image(picture: String, pin: bool) -> Texture2D:
	var key := "live %s %s" % [picture, pin]
	if not _images.has(key):
		var rows: Array = PICTURES.get(picture, [])
		_images[key] = Markers.plate_image(rows, LIVE, FACE) if pin else Markers.outlined_image(rows, LIVE)
	return _images[key]


## The marks of the rare phenomena that run (`calendar`, Calendar) on the lands of `knowledge` they come to
## (Knowledge.lands_of): [the phenomenon's record, x, z] each.
static func running(knowledge, calendar) -> Array:
	var out := []
	if knowledge == null or calendar == null:
		return out
	for p: Array in calendar.running:
		var r := Phenomena.get_record(p[0])
		if p.size() == 2 and PICTURES.has(r.get("mark", "")):
			for l: Array in knowledge.lands_of(r):
				out.append([r, l[1], l[2]])
	return out


## The circles in which what fell from the sky lies (`calendar`, Calendar): [the phenomenon's record, the middle (cells)] each.
static func circles(calendar) -> Array:
	var out := []
	for p: Array in calendar.running if calendar != null else []:
		if p.size() == 4:
			out.append([Phenomena.get_record(p[0]), Vector2(p[2], p[3])])
	return out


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
