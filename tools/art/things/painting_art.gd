extends RefCounted
## The pictures canvases come painted with from the workbench (backlog 2в item 10, user
## 2026-12-16: «при изготовлении картин добавь на них сразу рисунки»; cleared and painted anew
## at will): drawn point by point here and written into the items' `canvas_picture` by
## tools/art/make_paintings.gd.

const Picture := preload("res://src/shared/game/people/picture.gd")

## The canvases drawn here and the frame each comes in (its place in the item's `canvas_frames`:
## walnut, oak, birch, black, red, gold, green, blue).
const FRAMES := {"tools:canvas_small": 1, "tools:canvas_wide": 0, "tools:canvas_tall": 5, "tools:canvas_large": 3,
	"tools:canvas_mini": 2, "tools:canvas_mini_wide": 7, "tools:canvas_mini_tall": 6}

## The woven rugs (backlog 2г item 25) and the pattern each comes woven with (see _woven).
const RUGS := ["tools:rug", "tools:rug_mat", "tools:rug_wide", "tools:rug_large", "tools:rug_runner"]


## The letters of the painted points: a dye of DYES a string, its light, middle and dark shade.
const SHADES := ["cbB", "yYu", "leE", "wWS", "htT", "rRd", "kKx", "gGz", "oOq", "pPi", "vVm", "aAM"]

## The dyes the pictures are painted with, in the order of SHADES.
const DYES := ["plants:dye_blue", "plants:dye_yellow", "plants:dye_green", "plants:dye_white", "plants:dye_brown",
	"plants:dye_red", "plants:dye_black", "plants:dye_grey", "plants:dye_ochre", "plants:dye_pink", "plants:dye_violet",
	"plants:dye_purple"]

## The pictures, point by point, a row a string, a letter of SHADES a point (user 2026-12-18: «перерисуй
## картины более детально, в стиле нашей игры»): a sunset over the sea with a dark cape on the small one,
## hills under a snowy peak with a tree, a path and a sheep on the wide, a portrait of a lady in red on
## the tall, a log cabin with a lit window among snowy firs under the moon on the large, a poppy on the
## tiny one, a sailing boat by an island with gulls on the strip, a lighthouse at night on the narrow.
const PICTURES := {
	"tools:canvas_small": [
		"vvvvvvvvvvvvvvvv",
		"vvvvvvvvvvvvPvPv",
		"vvaaaaavvvvvvPvv",
		"aaaaPPPPaavvvvvv",
		"pppppppppppaaaap",
		"ppppppppppPPPPPp",
		"oooooowyyyoooooo",
		"oooooywwwyyooooo",
		"MMooyywwwwyyoOOo",
		"AMMbbyyyyyybbbbb",
		"bccbbboyyobbbbbb",
		"bbbbbbbyyybbbccb",
		"BbbbbbboOybbbbbB",
		"BBBccbbbyobbbBBB",
		"BBBBBBbOobBBBBBB",
		"BBBBBBBBoBBBccBB",
	],
	"tools:canvas_wide": [
		"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
		"bbbbbwwbbbbbbbbbbbbbbbbbbbbbbbbb",
		"ccccwwwwwcwwcccccccccccccccccccc",
		"ccwwwwwwwwwwwccccccccccccwwwcccc",
		"cccSSSSSSSSccccccScccccwwwwwwwcc",
		"cccccccccccccccwwSSSccccSSSSSccc",
		"ccccclelccWWWwwwwSSSSScccccccccW",
		"cccclllelevvggwwgSGSGGGccccccWWv",
		"WWWllleeeEggggwggGSSGGGGGWWWWvll",
		"vvvlleeeElellggggGGGGGGGGGvlllee",
		"vvllEeEEleeEelllgGGGGGGGlwwKeeee",
		"leeeeETEeeEeeeeelllGGllleSSeeeee",
		"eEEEEETeeeTeeeeeoohlleeeeKKeeeEE",
		"EEEEEETEEEEeeeeeeeooheeeeeEEEEyE",
		"EEyEEEEEEEEwEEeeeeeoooohErEEEEEE",
		"EEEEEErEEEEEEyEEEEEEEoopohEEwEEE",
	],
	"tools:canvas_tall": [
		"KEEEETTTTTTEEEEK",
		"EEEETtthhttTEEEE",
		"EEETthhtttttTEEE",
		"EETthttppppttTEE",
		"EETttpppppppptTE",
		"EETtpttppttptTEE",
		"EETtppxppxppTtEE",
		"EETtpPppopPptTEE",
		"EETtppppppppTTEE",
		"EETttpprrrpttTEE",
		"EETTtppppppTTEEE",
		"EETTttopppotTTEE",
		"EETTTtoppotTTTEE",
		"EEETTToppoTTTEEE",
		"EEERRwpppppwRREE",
		"EERRrwoyyyowrRRE",
		"ERRrRRwpypwRRdRE",
		"ERrRRRRwwwRRddRE",
		"RrRRRdRRRRRRddRR",
		"RrRRRdRRRRRddRRR",
		"RRRRddRRRRRdRRRR",
		"RRRddRRRrRRdRRRR",
		"RRRdRRRRrRRddRRR",
		"RRddRRRRRRRRdRRR",
	],
	"tools:canvas_large": [
		"mmmmmmmmmmmmwmmmmmmmmmmmmmmmmmmm",
		"mmwmmmmmmmmmmmmmmmmmmmmmmmmmmwmm",
		"mmmmmmmmmymmmmmmmmwmmmmyyyyymmmm",
		"mmmmmmmwmmmmmmmmmmmmmmmwwyYymmmm",
		"mmmmmmmmmmmmmmmwmmmmmmywyyyyymmm",
		"BBBBBBBBBBBBBBBBBBBBBByyYyyYyBGB",
		"BBBBBBwBBBBBBBBBBBBwBBByyYyyBGBB",
		"BBBBBBBBBBwBBBBBByBBBBByyyyyBgBB",
		"BBBwwBBBBBBBBBBBBBBBwBBBBBBBgBBB",
		"BBBwwwBBBBBBBBwBBBBBBBBBBBBBKBwB",
		"BBBEWEBBBBwBBBBBBBBBBBBBBBBBKBBB",
		"VVwwEWwVVwwwVVVVVVVVVVSSSSSSSVVV",
		"VVEEEEEVVEWEVWWwWWWWWSwwwwwwwSVV",
		"VVEEEWEVwwEWwSwwWSSSSwwwwwwwwwSV",
		"WwwwEWWwEEEEESEEESwSwwwwwwwwwwSW",
		"wwWEEEEEEEEWEwwEWwwWTTTTTTTTTTSS",
		"EEEEEEWwwwEWWEEEEEEETtTyyTtTTTSS",
		"wEWwTwwEEEEEEEwTwwEWwtTyyTtTTTww",
		"EEEEcccEEEEEWEccEEEEETTTTTTTTTww",
		"wTwwwwwwwwTwwwwwwwTcccyyyccccccw",
		"ccccccWcccccccccccccccoowwWWWWWW",
		"WWWWWWWWWWWWWWWWWWWWWWWoWWWWWWWW",
		"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
		"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
	],
	"tools:canvas_mini": [
		"cccccccc",
		"cccdRdcc",
		"ccdrrRdc",
		"ccRrxRdc",
		"ccdRRddc",
		"cccdeccc",
		"leccelec",
		"EeEeEeEE",
	],
	"tools:canvas_mini_wide": [
		"ccccccccccccYyYc",
		"ccccccTcccccyyyY",
		"cKccccTwccccYyYc",
		"KcKccWTwwccccccc",
		"ccccWWTwwwccceEc",
		"cccttttttttceEEE",
		"bwbbTTTTTTTbbwbB",
		"BBbBBwBBBbBBBBbB",
	],
	"tools:canvas_mini_tall": [
		"mmmmmmmm",
		"YmmddmmY",
		"yYKyyKYy",
		"mmddddmm",
		"mmmwSmmm",
		"mwmRdmmm",
		"mmmwSmmm",
		"mmRRddmw",
		"mmwwwSmm",
		"mmRRRdmm",
		"mmwKwSmm",
		"mgGGGGzm",
		"gGGGGGzz",
		"bwBbBwbB",
		"BbBBbBBB",
		"BBBBBBBB",
	],
}


## A picture to show on canvas `id` (Picture text, see PICTURES), each in a frame of another colour; ""
## for another canvas.
static func painting(id: String) -> String:
	if RUGS.has(id):
		return _rug(id)
	if not FRAMES.has(id) or not PICTURES.has(id):
		return ""
	var size := Picture.size_of(id)
	var rows: Array = PICTURES[id]
	var pts := PackedByteArray()
	pts.resize(size.x * size.y)
	for y in mini(size.y, rows.size()):
		var row: String = rows[y]
		for x in mini(size.x, row.length()):
			pts[y * size.x + x] = _point(row[x])
	return Picture.write(PackedStringArray(DYES), pts, FRAMES[id])


## The point of letter `ch` (see SHADES): 1 + 3 × dye + shade, 0 (bare) for another letter.
static func _point(ch: String) -> int:
	for dye in SHADES.size():
		var shade: int = SHADES[dye].find(ch)
		if shade >= 0:
			return 1 + dye * 3 + shade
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
			# The old red rug (tools/art/voxels/voxel_art.gd drew it so before it was woven to a pattern):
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
