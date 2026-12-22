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
	# The faces of wood and how bright each is.
	var wood: Array[Vector2i] = []
	var lit := PackedFloat32Array()
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for at: Vector2i in cells:
		var c: Color = cells[at]
		var of_it: int = stuff.get(Color(c.r, c.g, c.b), 0)
		if of_it == WOOD:
			wood.append(at)
			lit.append(c.v)
			lo = lo.min(at)
			hi = hi.max(at)
		elif of_it == IRON:
			out[at] = IRON
	if wood.is_empty():
		return out
	# They as a sheet of rows with a bare edge round it, so that a look at the faces beside one is a step of its index.
	var row := hi.x - lo.x + 3
	var sheet := PackedFloat32Array()
	sheet.resize(row * (hi.y - lo.y + 3))
	sheet.fill(-1.0)
	var places := PackedInt32Array()
	for i in wood.size():
		var place := (wood[i].y - lo.y + 1) * row + wood[i].x - lo.x + 1
		places.append(place)
		sheet[place] = lit[i]
	var u := _runs(sheet, places, 1)
	var v := _runs(sheet, places, row)
	for i in wood.size():
		var place := places[i] * 3
		var along_u := u[place + 1] * 2 + u[place + 2] >= v[place + 1] * 2 + v[place + 2]
		var long := u if along_u else v
		var across := v if along_u else u
		var wide := across[place + 1]
		var first := across[place] / row + lo.y - 1 if along_u else across[place] % row + lo.x - 1
		if wide >= WIDE:
			# A plain side: boards of its own, alike in width.
			var at := (wood[i].y if along_u else wood[i].x) - first
			var boards := roundi(wide / (WIDE * 0.5 + 0.5))
			first += at * boards / wide * wide / boards
		var way := SMALL if wide < 2 or long[place + 2] < 4 else (ALONG_U if along_u else ALONG_V)
		out[wood[i]] = way * 64 + 1 + posmod(first, FIRST_ROWS)
	return out


## The runs of wood along one way of the grain, `step` the way on `sheet`: for each of `places` on it, from three times the
## place on, [the first place of the board there, how many faces it is long, how many the piece of wood it is of].
static func _runs(sheet: PackedFloat32Array, places: PackedInt32Array, step: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(sheet.size() * 3)
	for start in places:
		var lit := sheet[start]
		var before := sheet[start - step]
		if before >= 0.0 and absf(before - lit) <= NEAR:
			continue
		# The piece of wood from here on, board by board.
		var from := start
		var place := start
		while true:
			var next := place + step
			var then := sheet[next]
			var on := then >= 0.0 and absf(then - lit) <= NEAR
			if not on or absf(then - lit) > SAME:
				var long := (next - from) / step
				for k in range(from, next, step):
					out[k * 3] = from
					out[k * 3 + 1] = long
				from = next
			if not on:
				break
			place = next
			lit = then
		var all := (from - start) / step
		for k in range(start, from, step):
			out[k * 3 + 2] = all
	return out


## The alpha of a face on board `board` (of), 0 for neither wood nor iron.
static func alpha(board: int) -> float:
	return (board + 0.5) / 255.0 if board > 0 else 0.5
