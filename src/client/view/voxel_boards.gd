extends RefCounted
## The boards of a wooden thing set down (a chest, a table, a fence): which of them each open face of its model lies on, so
## that the world shader (`board_look`) gives each board of each thing a tone, knots and scratches of its own and two
## chests side by side are not alike to a pixel. A board is a strip of voxels of the wood's one colour, the way it runs its
## grain; the darker lines a model draws between its boards part them, and a plain side wider than WIDE is taken as several.
##
## A face's board goes into its colour's alpha: 64 times the way of its grain (ALONG_U, ALONG_V, or SMALL, a bit of wood too
## small for marks: a tone alone), and 1 more than the board's first row across the grain on the model, by FIRST_ROWS.
## Half, as every other voxel's face has it, is no board.

const ALONG_U := 1
const ALONG_V := 2
const SMALL := 3
const FIRST_ROWS := 62
## The code of the iron on a wooden thing (hoops, bands, nails), which rusts.
const IRON := 1
## A side of one colour this many voxels across the grain or more is boards about WIDE / 2 wide.
const WIDE := 6
## How far, in brightness, two voxels of one board may differ, and those of one piece of wood.
const SAME := 0.03
const NEAR := 0.13


## Whether colour `c` is wood's: brown, neither brass nor the dark iron of hoops.
static func wood(c: Color) -> bool:
	return c.h > 0.03 and c.h < 0.115 and c.s > 0.36 and c.v > 0.2 and c.v < 0.85


## Whether colour `c` is iron's: a bluish grey (stone's are warm).
static func iron(c: Color) -> bool:
	return c.s < 0.2 and c.s > 0.02 and c.h > 0.5 and c.h < 0.78 and c.v < 0.75


## The alpha of the faces of one side and layer of a model: `cells` their voxels' colours by Vector2i(u, v) (the axes of
## VoxelModel.merged_faces) -> the alpha of those of wood.
static func of(cells: Dictionary) -> Dictionary:
	var out := {}
	var runs := [{}, {}]
	for way in 2:
		var step := Vector2i(1, 0) if way == 0 else Vector2i(0, 1)
		for at: Vector2i in cells:
			if not wood(cells[at]) or _joins(cells, at - step, at, NEAR):
				continue
			# From the strip's first voxel on: how long it is, and how long each piece of one colour in it.
			var strip: Array[Vector2i] = [at]
			while _joins(cells, strip[-1], strip[-1] + step, NEAR):
				strip.append(strip[-1] + step)
			var from := 0
			for i in range(1, strip.size() + 1):
				if i == strip.size() or not _joins(cells, strip[i - 1], strip[i], SAME):
					for k in range(from, i):
						runs[way][strip[k]] = [strip[from], i - from, strip.size()]
					from = i
	for at: Vector2i in runs[0]:
		var u: Array = runs[0][at]
		var v: Array = runs[1][at]
		var along_u: bool = u[1] * 2 + u[2] >= v[1] * 2 + v[2]
		var long: Array = u if along_u else v
		var across: Array = v if along_u else u
		var first: int = across[0].y if along_u else across[0].x
		if across[1] >= WIDE:
			# A plain side: boards of its own, alike in width.
			var row: int = (at.y if along_u else at.x) - first
			var boards := roundi(across[1] / (WIDE * 0.5 + 0.5))
			first += floori(floorf(float(row * boards) / across[1]) * across[1] / boards)
		var way := SMALL if across[1] < 2 or long[2] < 4 else (ALONG_U if along_u else ALONG_V)
		out[at] = (way * 64 + 1 + posmod(first, FIRST_ROWS) + 0.5) / 255.0
	for at: Vector2i in cells:
		if iron(cells[at]):
			out[at] = (IRON + 0.5) / 255.0
	return out


static func _joins(cells: Dictionary, a: Vector2i, b: Vector2i, by: float) -> bool:
	return cells.has(a) and cells.has(b) and wood(cells[a]) and wood(cells[b]) and absf(cells[a].v - cells[b].v) <= by
