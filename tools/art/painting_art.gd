extends RefCounted
## The pictures canvases come painted with from the workbench (backlog 2в item 10, user
## 2026-12-16: «при изготовлении картин добавь на них сразу рисунки»; cleared and painted anew
## at will): drawn point by point here and written into the items' `canvas_picture` by
## tools/make_paintings.gd.

const Picture := preload("res://src/shared/game/picture.gd")

## The canvases drawn here and the frame each comes in (its place in the item's `canvas_frames`:
## walnut, oak, birch, black, red, gold, green, blue).
const FRAMES := {"tools:canvas_small": 1, "tools:canvas_wide": 0, "tools:canvas_tall": 5, "tools:canvas_large": 3,
	"tools:canvas_mini": 2, "tools:canvas_mini_wide": 7, "tools:canvas_mini_tall": 6}

## The woven rugs (backlog 2г item 25) and the pattern each comes woven with (see _woven).
const RUGS := ["tools:rug", "tools:rug_mat", "tools:rug_wide", "tools:rug_large", "tools:rug_runner"]


## A picture to show on canvas `id` (Picture text): a sunset over the sea on the small one,
## hills under a cloudy sky on the wide, a portrait on the tall, a winter night on the large, a
## poppy on the tiny one, a sailing boat on the strip, a lighthouse on the narrow; each in a
## frame of another colour; "" for another canvas.
static func painting(id: String) -> String:
	if RUGS.has(id):
		return _rug(id)
	if not FRAMES.has(id):
		return ""
	var size := Picture.size_of(id)
	var dyes := PackedStringArray(["plants:dye_blue", "plants:dye_yellow", "plants:dye_green", "plants:dye_white",
		"plants:dye_brown", "plants:dye_red", "plants:dye_black", "plants:dye_grey", "plants:dye_ochre", "plants:dye_pink",
		"plants:dye_violet", "plants:dye_purple"])
	var pts := PackedByteArray()
	pts.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			pts[y * size.x + x] = _painted(id, x, y, size)
	return Picture.write(dyes, pts, FRAMES[id])


## The point (x, y) of the picture on canvas `id` (see painting): 1 + 3 × dye + shade.
static func _painted(id: String, x: int, y: int, size: Vector2i) -> int:
	var BLUE := 0
	var YELLOW := 1
	var GREEN := 2
	var WHITE := 3
	var BROWN := 4
	var RED := 5
	var BLACK := 6
	var GREY := 7
	var OCHRE := 8
	var PINK := 9
	var VIOLET := 10
	var PURPLE := 11
	var d := func(dye: int, shade: int) -> int: return 1 + dye * 3 + shade
	match id:
		"tools:canvas_small":
			var sun := Vector2(x - 7.5, y - 7.0).length()
			if y < 9:
				if sun < 3.5:
					return d.call(YELLOW, 0)
				return d.call(PINK, 0) if y < 3 else d.call(OCHRE, 0) if y < 6 else d.call(YELLOW, 1)
			if absi(x * 2 - 15) <= 6 - (y - 9) and y % 2 == 1:
				return d.call(YELLOW, 0)
			return d.call(BLUE, 1) if y < 12 else d.call(BLUE, 2)
		"tools:canvas_wide":
			var hill := 9.0 + 2.0 * sin(x * 0.35) + (1.0 if x > 20 else 0.0)
			var far := 7.0 + 2.5 * sin(x * 0.2 + 1.5)
			if y >= hill + 3:
				return d.call(GREEN, 2) if (x * 7 + y * 3) % 11 == 0 else d.call(GREEN, 1)
			if y >= hill:
				return d.call(GREEN, 0) if (x + y) % 5 != 0 else d.call(YELLOW, 0)
			if y >= far:
				return d.call(GREY, 1) if y > far + 1 else d.call(WHITE, 1)
			if (Vector2(x - 8, (y - 3) * 2).length() < 4.5) or (Vector2(x - 23, (y - 2) * 2).length() < 3.5):
				return d.call(WHITE, 0)
			return d.call(BLUE, 0)
		"tools:canvas_tall":
			var face := Vector2(x - 7.5, (y - 8.5) * 0.8).length()
			if y >= 16:
				return d.call(RED, 1) if absi(x * 2 - 15) <= 11 else d.call(OCHRE, 2)
			if y >= 14 and absi(x * 2 - 15) <= 3:
				return d.call(PINK, 0)
			if face < 4.2:
				if y == 8 and (x == 6 or x == 9):
					return d.call(BLACK, 1)
				if y == 11 and x >= 6 and x <= 9:
					return d.call(RED, 0)
				return d.call(PINK, 0) if x > 5 else d.call(PINK, 1)
			if Vector2(x - 7.5, (y - 7.0) * 0.9).length() < 5.2 and y < 12:
				return d.call(BROWN, 1)
			return d.call(OCHRE, 2) if (x + y) % 2 == 0 else d.call(BROWN, 2)
		"tools:canvas_large":
			var moon := Vector2(x - 24, y - 5).length()
			var ground := 18 + int(1.5 * sin(x * 0.4))
			if y >= ground:
				return d.call(WHITE, 0) if y > ground else d.call(WHITE, 1)
			for tree: Vector2i in [Vector2i(5, 18), Vector2i(11, 19), Vector2i(16, 17)]:
				var up := tree.y - y
				if up >= 0 and up < 11 and absi(x - tree.x) <= (11 - up) / 3:
					return d.call(GREEN, 2) if (up + x) % 3 != 0 else d.call(WHITE, 0)
			if moon < 3.0:
				return d.call(YELLOW, 0)
			if moon < 4.0:
				return d.call(VIOLET, 0)
			if (x * 13 + y * 7) % 37 == 0:
				return d.call(WHITE, 0)
			return d.call(VIOLET, 2) if y < 6 else d.call(BLUE, 2) if y < 13 else d.call(PURPLE, 2)
		"tools:canvas_mini":
			var c := Vector2i(x, y) - Vector2i(4, 2)
			if c == Vector2i.ZERO:
				return d.call(YELLOW, 1)
			if absi(c.x) + absi(c.y) == 1:
				return d.call(RED, 1)
			if absi(c.x) == 1 and absi(c.y) == 1:
				return d.call(RED, 2)
			if x == 4 and y >= 4 or Vector2i(x, y) in [Vector2i(5, 5), Vector2i(3, 6)]:
				return d.call(GREEN, 2)
			if y >= 6:
				return d.call(GREEN, 0) if (x + y) % 3 == 0 else d.call(GREEN, 1)
			return d.call(BLUE, 0)
		"tools:canvas_mini_wide":
			if y >= 5:
				if (x + y * 3) % 5 == 0:
					return d.call(WHITE, 0)
				return d.call(BLUE, 2) if y == 7 else d.call(BLUE, 1)
			if y == 4 and x >= 3 and x <= 10 or y == 5 and x >= 4 and x <= 9:
				return d.call(BROWN, 1) if y == 4 else d.call(BROWN, 2)
			if x == 6 and y <= 3:
				return d.call(BROWN, 2)
			if x > 6 and x - 6 <= y + 1 and y <= 3:
				return d.call(WHITE, 0) if x < 9 else d.call(WHITE, 1)
			if Vector2(x - 13, y - 1.5).length() < 1.6:
				return d.call(YELLOW, 0)
			return d.call(BLUE, 0)
		"tools:canvas_mini_tall":
			if y >= 13:
				return d.call(WHITE, 0) if (x * 3 + y) % 5 == 0 else d.call(BLUE, 1) if y < 15 else d.call(BLUE, 2)
			if y >= 11:
				return d.call(GREY, 1) if (x + y) % 3 != 0 else d.call(GREY, 2)
			if y == 1 and x >= 3 and x <= 4:
				return d.call(RED, 2)
			if y >= 2 and y <= 3 and x >= 3 and x <= 4:
				return d.call(YELLOW, 0)
			if y >= 2 and y <= 3 and (x == 1 or x == 6):
				return d.call(YELLOW, 1)
			var half := 1.0 + (y - 4) * 0.15
			if y >= 4 and absf(x - 3.5) <= half:
				return d.call(RED, 1) if ((y - 4) / 2) % 2 == 0 else d.call(WHITE, 0)
			return d.call(BLUE, 0)
	return 0


## The pattern rug `id` comes woven with (Picture text): the old red rug's (a pale border, blue
## stripes, pale dots; its red is the first dye, so an old rug dyed in a vat keeps its colour,
## Picture.clean), and folk patterns in red, ochre, black and blue on the bare linen: a stepped
## diamond on the little rug, three diamonds on the wide one, a medallion with corner pieces in a
## double border on the large one, zigzags on the runner.
static func _rug(id: String) -> String:
	var size := Picture.size_of(id)
	var dyes := PackedStringArray(["plants:dye_red", "plants:dye_ochre", "plants:dye_black", "plants:dye_blue",
		"plants:dye_white", "plants:dye_green"])
	if id == "tools:rug":
		dyes = PackedStringArray(["plants:dye_red", "plants:dye_blue"])
	var pts := PackedByteArray()
	pts.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			pts[y * size.x + x] = _woven(id, x, y, size)
	return Picture.write(dyes, pts, 0)


## The point (x, y) of rug `id`'s pattern (see _rug): 1 + 3 × dye + shade, 0 bare linen.
static func _woven(id: String, x: int, y: int, size: Vector2i) -> int:
	var RED := 0
	var OCHRE := 1
	var BLACK := 2
	var BLUE := 3
	var WHITE := 4
	var GREEN := 5
	var d := func(dye: int, shade: int) -> int: return 1 + dye * 3 + shade
	# Distance in from the nearest edge.
	var edge := mini(mini(x, size.x - 1 - x), mini(y, size.y - 1 - y))
	match id:
		"tools:rug":
			# The old red rug (tools/art/voxel_art.gd drew it so before it was woven to a pattern):
			# its red is dye 0, its blue dye 1 (RED, OCHRE here).
			if edge == 0:
				return 0
			if y == 2 or y == size.y - 3:
				return d.call(OCHRE, 1)
			if (x + y) % 6 == 0 and y > 2 and y < size.y - 3:
				return 0
			return d.call(RED, 1)
		"tools:rug_mat":
			if edge == 0:
				return d.call(BLACK, 1)
			# A stepped diamond in the middle, rings by the city-block distance, on red.
			var r := absi(x * 2 - 15) / 2 + absi(y * 2 - 7) / 2
			if r == 0:
				return d.call(WHITE, 0)
			if r == 1:
				return d.call(OCHRE, 0)
			if r == 2:
				return d.call(BLACK, 1)
			if r == 3 and (x + y) % 2 == 0:
				return d.call(OCHRE, 1)
			return d.call(RED, 1)
		"tools:rug_wide":
			if edge == 0:
				return d.call(BLUE, 2)
			if y == 1 or y == size.y - 2:
				return d.call(OCHRE, 1) if x % 4 < 2 else d.call(RED, 2)
			if y == 2 or y == size.y - 3:
				return d.call(BLUE, 2)
			# Three diamonds side by side, each 8 points wide.
			var cx := (x / 8) * 8 + 3.5
			var r := int(absf(x - cx) + absf(y - 7.5))
			if r <= 1:
				return d.call(WHITE, 0)
			if r == 2 or r == 3:
				return d.call(BLUE, 1) if x / 8 == 1 else d.call(GREEN, 1)
			if r == 4:
				return d.call(OCHRE, 0)
			if r == 5:
				return d.call(BLACK, 1)
			return d.call(RED, 1)
		"tools:rug_large":
			if edge == 0 or edge == 4:
				return d.call(BLACK, 1)
			if edge >= 1 and edge <= 3:
				# The border: a running zigzag along it.
				var along := x if y < 4 or y >= size.y - 4 else y
				var wave := absi(along % 4 - 2)
				return d.call(OCHRE, 1) if edge - 1 == wave or edge - 1 == wave - 1 else d.call(BLUE, 2)
			# Corner pieces: a quarter diamond in each corner of the field.
			var fx := mini(x - 5, size.x - 6 - x)
			var fy := mini(y - 5, size.y - 6 - y)
			if fx + fy < 3:
				return d.call(BLUE, 1)
			if fx + fy == 3:
				return d.call(OCHRE, 0)
			# The medallion: a stepped diamond, wider than tall.
			var r := int(absf(x - 15.5) * 0.6 + absf(y - 11.5))
			if r <= 1:
				return d.call(BLUE, 1)
			if r == 2:
				return d.call(WHITE, 0)
			if r == 3 or r == 4:
				return d.call(OCHRE, 0)
			if r == 5:
				return d.call(BLACK, 1)
			if r == 6 and (x + y) % 2 == 0:
				return d.call(OCHRE, 1)
			return d.call(RED, 1)
		"tools:rug_runner":
			if y == 0 or y == size.y - 1:
				return d.call(BLACK, 1)
			# Zigzags along the runner, in red and ochre on the linen.
			var wave := absi(x % 6 - 3)
			var row := y - 1
			if row == wave or row == wave + 3:
				return d.call(RED, 1)
			if row == wave + 1:
				return d.call(OCHRE, 0)
			if x % 6 == 0 and (row == 0 or row == 5):
				return d.call(BLUE, 2)
			return 0
	return 0
