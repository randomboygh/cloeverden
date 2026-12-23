extends RefCounted
## A count («×200») in digits half as wide as the font's and as tall, for a cell too small for the font's: in the craft
## queue's, 24 px, «×200» takes 32 px in the font and 18 in these (the user's pick, 2026-12-22). Each sign with its dark
## outline is a picture of the interface's atlas (UiAtlas), so the numbers of a row of cells are drawn in one call.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")

## The height of a digit and the gap between two signs, in pixels.
const HEIGHT := 7
const GAP := 1
## The signs' pixels, the top row first.
const PIXELS := {
	"0": [".##.", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."],
	"1": [".#.", "##.", ".#.", ".#.", ".#.", ".#.", "###"],
	"2": [".##.", "#..#", "...#", "..#.", ".#..", "#...", "####"],
	"3": [".##.", "#..#", "...#", ".##.", "...#", "#..#", ".##."],
	"4": ["#..#", "#..#", "#..#", "####", "...#", "...#", "...#"],
	"5": ["####", "#...", "###.", "...#", "...#", "#..#", ".##."],
	"6": [".##.", "#...", "#...", "###.", "#..#", "#..#", ".##."],
	"7": ["####", "...#", "...#", "..#.", ".#..", ".#..", ".#.."],
	"8": [".##.", "#..#", "#..#", ".##.", "#..#", "#..#", ".##."],
	"9": [".##.", "#..#", "#..#", ".###", "...#", "...#", ".##."],
	"×": ["...", "...", "...", "#.#", ".#.", "#.#", "..."],
}
## The signs' pictures, each made when first drawn: sign -> its texture, the outline a pixel round it.
static var _pictures := {}


## How wide `text`, digits and «×», is without its outline.
static func width(text: String) -> int:
	var w := 0
	for ch in text:
		w += PIXELS[ch][0].length() + GAP
	return maxi(0, w - GAP)


## `text` as it goes into `room` pixels: without its «×» when it is too wide with it («×1600» sling stones).
static func fitted(text: String, room: float) -> String:
	return text if width(text) <= room else text.trim_prefix("×")


## Draws `text` on canvas item `on`, the right bottom corner of its last digit at `corner`.
static func draw(on: RID, text: String, corner: Vector2, tint: Color) -> void:
	var at := (corner - Vector2(width(text), HEIGHT)).round() - Vector2.ONE
	for ch in text:
		_picture(ch).draw(on, at, tint)
		at.x += PIXELS[ch][0].length() + GAP


static func _picture(ch: String) -> Texture2D:
	if not _pictures.has(ch):
		var rows: Array = PIXELS[ch]
		var img := Image.create_empty(rows[0].length() + 2, HEIGHT + 2, false, Image.FORMAT_RGBA8)
		var ink: Array[Vector2i] = []
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					ink.append(Vector2i(x + 1, y + 1))
		for p in ink:
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				img.set_pixelv(p + d, UiStyle.EDGE)
		for p in ink:
			img.set_pixelv(p, UiStyle.INK)
		_pictures[ch] = UiAtlas.add(img)
	return _pictures[ch]
