extends RefCounted
## The boards of a wooden thing set down (a chest, a table, a fence): which of them each open face of its model lies on, so
## that the world shader (`board_look`) gives each board of each thing a tone, knots and scratches of its own and two
## chests side by side are not alike to a pixel. A board is a strip of voxels of the wood's one colour, the way it runs its
## grain; the darker lines a model draws between its boards part them, and a plain side wider than WIDE is taken as several.
##
## A face's board goes into its colour's alpha, a byte: 64 times the way of its grain (ALONG_U, ALONG_V, or SMALL, a bit of
## wood too small for marks: a tone alone), and 1 more than the board's first row across the grain on the model, by
## FIRST_ROWS; IRON for the iron on it (hoops, bands, nails), which rusts. Half, as every other voxel's face has it, is
## neither.
##
## What is wood and iron goes by the colours of the thing's own model (`colours`), of the stuffs its item says it is made of
## (`weathers`), so the bread on a table, the books on a shelf, the cloth dyed brown and the picture in its frame are not.

const ALONG_U := 1
const ALONG_V := 2
const SMALL := 3
const FIRST_ROWS := 62
const WOOD := 2
const IRON := 1
## A side of one colour this many voxels across the grain or more is boards about WIDE / 2 wide.
const WIDE := 6
## How far, in brightness, two voxels of one board may differ, and those of one piece of wood.
const SAME := 0.03
const NEAR := 0.13


## The colours of model `m` that are the stuffs `weathers` (an item's: "wood", its browns, neither brass nor the dark iron of
## hoops; "iron", its bluish greys, stone's being warm): colour -> WOOD or IRON.
static func colours(m, weathers: Array) -> Dictionary:
	var out := {}
	if weathers.is_empty():
		return out
	var seen := {}
	for p: Vector3i in m.voxels:
		seen[m.voxels[p]] = true
	for c: Color in seen:
		if "wood" in weathers and c.h > 0.03 and c.h < 0.115 and c.s > 0.36 and c.v > 0.2 and c.v < 0.85:
			out[Color(c.r, c.g, c.b)] = WOOD
		elif "iron" in weathers and c.h > 0.5 and c.h < 0.78 and c.s > 0.02 and c.s < 0.2 and c.v < 0.75:
			out[Color(c.r, c.g, c.b)] = IRON
	return out


## The boards of one side and layer of a model: `cells` its open faces' colours by Vector2i(u, v) (the axes of
## VoxelModel.merged_faces; their alpha is not looked at), `stuff` its colours of wood and iron (colours) -> the byte of the
## alpha of those of wood and iron.
static func of(cells: Dictionary, stuff: Dictionary) -> Dictionary:
	var out := {}
	# The faces of wood: how bright each is.
	var wood := {}
	for at: Vector2i in cells:
		var c: Color = cells[at]
		match stuff.get(Color(c.r, c.g, c.b), 0):
			WOOD:
				wood[at] = c.v
			IRON:
				out[at] = IRON
	if wood.is_empty():
		return out
	# By the way of the grain, along u and along v: [the first of a board's faces, how many it is long, how many the piece of
	# wood it is of].
	var runs := [{}, {}]
	for way in 2:
		var step := Vector2i(1, 0) if way == 0 else Vector2i(0, 1)
		for at: Vector2i in wood:
			if _joins(wood, at - step, at, NEAR):
				continue
			var strip: Array[Vector2i] = [at]
			while _joins(wood, strip[-1], strip[-1] + step, NEAR):
				strip.append(strip[-1] + step)
			var from := 0
			for i in range(1, strip.size() + 1):
				if i == strip.size() or not _joins(wood, strip[i - 1], strip[i], SAME):
					var run := [strip[from], i - from, strip.size()]
					for k in range(from, i):
						runs[way][strip[k]] = run
					from = i
	for at: Vector2i in wood:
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
		out[at] = way * 64 + 1 + posmod(first, FIRST_ROWS)
	return out


## The alpha of a face on board `board` (of), 0 for neither wood nor iron.
static func alpha(board: int) -> float:
	return (board + 0.5) / 255.0 if board > 0 else 0.5


static func _joins(wood: Dictionary, a: Vector2i, b: Vector2i, by: float) -> bool:
	return wood.has(a) and wood.has(b) and absf(wood[a] - wood[b]) <= by
