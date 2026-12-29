extends RefCounted
## Small voxel model for furniture and details. A cell is 16x16x16 voxels and one
## voxel matches one texel of the terrain, so models look like pixel art from above.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelBoards := preload("res://src/client/view/models/voxel_boards.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")

const RES := 16

## Vector3i -> Color
var voxels := {}
## Vector3i -> true for voxels tinted by the season (leaves).
var foliage := {}
## Vector3i -> true for voxels that glow while the thing's fire burns (the coals of a forge, the
## mouth of a kiln): drawn as cold soot while it is out (cold).
var glowing := {}
## Vector3i -> true for voxels of glass (a greenhouse's panes): world.gdshader leaves out most
## of their texels in a fixed pattern of the screen (GLASS_VOXEL), so what is behind them shows,
## and they cast no shadow.
var glass := {}
## Vector3i -> true for voxels whose top is a dark cap of the build mode's cut of the floors
## (cut_below): a cross-section, shaded as the walls' caps (ChunkMesher.CAP_SHADE).
var capped := {}
## Whether its glowing voxels glint like a gem's now and then (ChunkMesher.GLINT_VOXEL): a druse's (ModelCells).
var glints := false
## Flag bits every face of the mesh carries besides its voxel's own: how the view in layers takes the thing as a
## whole (ChunkMesher.ROOM_VOXEL, LIGHT_VOXEL), 0 for a part of a building or of the rock. Set on a model of one's own
## (`marked`): those VoxelProps reads are shared by the things standing, lying and held.
var marks := 0
## Where the thing goes on past its cells, so has no end there and no contour (VoxelContour): bits 0 to 3 to the
## north, east, south, west (a fence's rails), 4 down (a window over the wall it is set in). Set, as `marks`, on a
## model of one's own.
var goes_on := 0
## Its colours that are wood and iron (VoxelBoards.colours), when it is a thing set down whose wood is drawn board by board, each
## such thing unlike the next: in its merged mesh and, in the heat, in the unmerged one (VoxelContour.EACH). Set, as `marks`,
## on a model of one's own.
var boards := {}
## Whether its faces are darker toward its creases (VoxelShade: NONE, HUNG, STANDS), a thing set down or hung up. Set, as
## `marks`, on a model of one's own.
var creases := VoxelShade.NONE
## How many voxels from its corner, along x and z, throw the shade on the floor (VoxelShade.floor_of); 0 is all of them. For a
## thing drawn wider than the cells it stands on (a carved pole): its shade reaches no farther than FloorShade looks.
var foot := 0


## In a model's PNG a voxel tinted by the season has this alpha (opaque voxels 255).
const FOLIAGE_ALPHA := 128
## In a model's PNG a voxel that glows while its fire burns (glowing) has this alpha.
const GLOW_ALPHA := 200
## In a model's PNG a voxel of glass (see glass) has this alpha.
const GLASS_ALPHA := 160
## The colour a glowing voxel takes while its fire is out: cold soot.
const COLD := Color(0.17, 0.15, 0.14)
## A merged face's board (VoxelBoards) is counted over its flag, from here on (more than every flag of MeshFaces together).
const BOARD_OVER := 1024


func set_voxel(p: Vector3i, c: Color, is_foliage := false, is_glow := false, is_glass := false) -> void:
	voxels[p] = c
	if is_foliage:
		foliage[p] = true
	if is_glow:
		glowing[p] = true
	if is_glass:
		glass[p] = true


## Sets voxel `p` as voxel `from` of model `m` is: its colour and what it is (foliage, glowing, glass).
func set_like(p: Vector3i, m, from: Vector3i) -> void:
	set_voxel(p, m.voxels[from], m.foliage.has(from), m.glowing.has(from), m.glass.has(from))


## The flag of voxel `p`'s faces (ChunkMesher.FOLIAGE_VOXEL, GLOW_VOXEL, GLASS_VOXEL) with the model's own `marks`.
func _flag(p: Vector3i) -> int:
	if foliage.has(p):
		return marks | ChunkMesher.FOLIAGE_VOXEL
	if glowing.has(p):
		return marks | (ChunkMesher.GLINT_VOXEL if glints else ChunkMesher.GLOW_VOXEL)
	return marks | (ChunkMesher.GLASS_VOXEL if glass.has(p) else 0)


## Whether voxel `p`'s face toward `p + dir` is hidden: by a voxel there, but one of glass
## hides only glass (the frame behind a pane, mostly left out, shows its own face).
func _hidden(p: Vector3i, dir: Vector3i) -> bool:
	var q := p + dir
	return voxels.has(q) and (not glass.has(q) or glass.has(p))


## Colour `c` of side `d` of voxel `p` as deep in a crease as it is there (VoxelShade.depth); a voxel that shines by itself
## keeps its own.
func _in_crease(c: Color, shade: VoxelShade, p: Vector3i, d: int) -> Color:
	var deep := shade.depth(p, d)
	if deep == 0 or glowing.has(p):
		return c
	var tone: float = VoxelShade.TONES[deep]
	return Color(c.r * tone, c.g * tone, c.b * tone, c.a)


## A copy of the model with its fire out: its glowing voxels cold soot (COLD), a little
## lighter where they glowed less, so the coals and the mouth still read.
func cold():
	var out = new()
	for p: Vector3i in voxels:
		var c: Color = voxels[p]
		if glowing.has(p):
			c = COLD.lerp(Color(0.3, 0.27, 0.25), clampf(c.get_luminance() - 0.4, 0.0, 0.5))
		out.set_voxel(p, c, foliage.has(p), false, glass.has(p))
	return out


## A copy of the model dyed: each voxel of a colour in `cloth` (an item's `model_cloth`, its first
## the main one) takes the middle of dye shades `shades` (Items.dye_shades), as much lighter or
## darker as it is than the main colour, so the cloth's folds and the wood's grain still read;
## `strength` of the dye's colour (an item's `dye_strength`), the rest the voxel's own.
func dyed(cloth: Array, shades: Array, strength := 1.0):
	if cloth.is_empty() or shades.size() != 3:
		return self
	var main: float = maxf((cloth[0] as Color).get_luminance(), 0.01)
	var to := {}
	for c: Color in cloth:
		var k: float = c.get_luminance() / main
		var s: Color = shades[1]
		# Lighter than the main colour: towards the light shade; darker: towards the dark one.
		var d: Color = s.lerp(shades[0], clampf((k - 1.0) * 2.0, 0.0, 1.0)) if k >= 1.0 \
				else s.lerp(shades[2], clampf((1.0 - k) * 2.0, 0.0, 1.0))
		d = c.lerp(d, strength)
		d.a = 1.0
		to[c.to_rgba32() | 0xff] = d
	var out = new()
	for p: Vector3i in voxels:
		var c: Color = voxels[p]
		out.set_voxel(p, to.get(c.to_rgba32() | 0xff, c), foliage.has(p), glowing.has(p))
	return out


## A copy of the model with each voxel of a colour of `from` in that of `to` at its place (an item's `model_trim`, `dyed_trim`).
func recoloured(from: Array, to: Array):
	if from.is_empty() or from.size() != to.size():
		return self
	var by := {}
	for i in from.size():
		by[(from[i] as Color).to_rgba32() | 0xff] = to[i]
	var out = new()
	for p: Vector3i in voxels:
		var c: Color = voxels[p]
		out.set_voxel(p, by.get(c.to_rgba32() | 0xff, c), foliage.has(p), glowing.has(p))
	return out


## The model in `img`, a row of square slices (the image's height wide), one per level
## from the ground up: a pixel is the voxel at its x and z (z down the slice), its
## colour the voxel's, transparent for none, FOLIAGE_ALPHA for a leaf, GLOW_ALPHA for a voxel that glows. `centred` puts the
## slice's middle at the origin (things lying on the ground); otherwise the slice's
## corner is (things placed on cells).
static func from_image(img: Image, centred: bool):
	var m = new()
	var size := img.get_height()
	if size == 0 or img.get_width() % size != 0:
		return m
	var shift := Vector3i(size / 2, 0, size / 2) if centred else Vector3i.ZERO
	for y in img.get_width() / size:
		for z in size:
			for x in size:
				var c := img.get_pixel(y * size + x, z)
				if c.a == 0.0:
					continue
				var leaf := c.a8 <= FOLIAGE_ALPHA
				var glow := c.a8 == GLOW_ALPHA
				var pane := c.a8 == GLASS_ALPHA
				c.a = 1.0
				m.set_voxel(Vector3i(x, y, z) - shift, c, leaf, glow, pane)
	return m


## The model as the image `from_image` reads (see there): slices of the smallest even
## size that holds every voxel (16 at least lying on the ground; placed on cells, a
## whole number of cells of 8 voxels, see Placed.sizes).
func to_image(centred: bool) -> Image:
	var size := 16 if centred else 8
	var top := 0
	for p: Vector3i in voxels:
		top = maxi(top, p.y + 1)
		if centred:
			size = maxi(size, 2 * maxi(maxi(-p.x, p.x + 1), maxi(-p.z, p.z + 1)))
		else:
			size = maxi(size, maxi(p.x, p.z) + 1)
	size += size & 1
	if not centred:
		size = ceili(size / 8.0) * 8
	var img := Image.create(size * maxi(top, 1), size, false, Image.FORMAT_RGBA8)
	var shift := Vector3i(size / 2, 0, size / 2) if centred else Vector3i.ZERO
	for p: Vector3i in voxels:
		var q: Vector3i = p + shift
		var c: Color = voxels[p]
		c = Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0), 1.0)
		if foliage.has(p):
			c.a8 = FOLIAGE_ALPHA
		elif glowing.has(p):
			c.a8 = GLOW_ALPHA
		elif glass.has(p):
			c.a8 = GLASS_ALPHA
		img.set_pixel(q.y * size + q.x, q.z, c)
	return img


## Mesh in voxel units (0..16); scale the instance by 1/16 to fit a cell.
## The model's height in voxels: its top voxel's level and one.
func top() -> int:
	var out := 0
	for p: Vector3i in voxels:
		out = maxi(out, p.y + 1)
	return out


## The same model (its voxels shared, not copied) whose mesh carries `bits` on every face (`marks`).
func marked(bits: int):
	var out = get_script().new()
	out.voxels = voxels
	out.foliage = foliage
	out.glowing = glowing
	out.glass = glass
	out.capped = capped
	out.glints = glints
	out.marks = bits
	out.goes_on = goes_on
	out.boards = boards
	out.creases = creases
	out.foot = foot
	return out


## The model cut at voxel level `rows` (the build mode's cut of the floors, Props): its voxels
## below it, those cut over closed by a dark cap (`capped`), not left hollow (user
## 2026-11-27: a door cut by the floors' cut showed its inside).
func cut_below(rows: int):
	var out = get_script().new()
	out.marks = marks
	out.goes_on = goes_on
	out.boards = boards
	out.creases = creases
	out.foot = foot
	for p: Vector3i in voxels:
		if p.y >= rows:
			continue
		out.set_like(p, self, p)
		if voxels.has(p + Vector3i.UP) and p.y + 1 >= rows:
			out.capped[p] = true
	return out


## The mesh of the model, a quad a voxel's open face. `faces`, when given, gets each quad's voxel and side (the
## ChunkMesher.DIRS index in w) in the mesh's order: quad k is vertices 4k to 4k + 3 (HullShade). After them comes the
## contour as `contour` says (VoxelContour.NONE, LONG or EACH); `sunk` of the model's lowest rows stand in the water.
func build_mesh(faces = null, contour := VoxelContour.LONG, sunk := 0) -> ArrayMesh:
	return whole_faces(faces, contour, sunk).to_mesh()


## The faces of build_mesh, not a mesh yet.
func whole_faces(faces = null, contour := VoxelContour.LONG, sunk := 0) -> MeshBuffers:
	var table := ChunkMesher.face_table()
	var buf := MeshBuffers.new()
	var zero_uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var no_tiles := float(ChunkMesher.NO_TILES)
	var on_board := _faces_on_boards() if contour == VoxelContour.EACH else {}
	var shade := VoxelShade.new(self) if creases != VoxelShade.NONE else null
	for key in voxels:
		var p: Vector3i = key
		var base := Vector3(p.x, p.y, p.z)
		for d in 6:
			var dir: Vector3i = ChunkMesher.DIRS[d]
			if _hidden(p, dir):
				continue
			var face: Dictionary = table[d]
			var pts := []
			for c in face.corners:
				pts.append(base + c)
			if faces != null:
				faces.append(Vector4i(p.x, p.y, p.z, d))
			var flag := _flag(p)
			# The world shader doubles the colour by its alpha (a snowdrift's relief shade,
			# see world.gdshader): half alpha keeps the voxel's own colour.
			var col: Color = voxels[p]
			if dir == Vector3i.UP and capped.has(p):
				col = Color(col.r * ChunkMesher.CAP_SHADE.r, col.g * ChunkMesher.CAP_SHADE.g, col.b * ChunkMesher.CAP_SHADE.b)
			if shade != null:
				col = _in_crease(col, shade, p, d)
			col.a = VoxelBoards.alpha(on_board.get(Vector4i(p.x, p.y, p.z, d), 0))
			buf.quad(pts, face.normal, zero_uv, col, Vector2(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, flag), no_tiles))
	VoxelContour.add(self, buf, contour, sunk)
	return buf


## The board of every open face of wood and iron, for build_mesh: Vector4i(its voxel, its side of ChunkMesher.DIRS) -> its byte
## (VoxelBoards.of), as merged_faces has it.
func _faces_on_boards() -> Dictionary:
	var out := {}
	if boards.is_empty():
		return out
	for d in 6:
		var dir: Vector3i = ChunkMesher.DIRS[d]
		var a := d / 2
		var u := 1 if a == 0 else 0
		var v := 1 if a == 2 else 2
		var layers := {}
		for p: Vector3i in voxels:
			if _hidden(p, dir) or dir == Vector3i.UP and capped.has(p):
				continue
			if not layers.has(p[a]):
				layers[p[a]] = {}
			layers[p[a]][Vector2i(p[u], p[v])] = voxels[p]
		for layer: int in layers:
			var on_board := VoxelBoards.of(layers[layer], boards)
			for at: Vector2i in on_board:
				var p := Vector3i.ZERO
				p[a] = layer
				p[u] = at.x
				p[v] = at.y
				out[Vector4i(p.x, p.y, p.z, d)] = on_board[at]
	return out


## `build_mesh` with the equal faces merged (optimization row 16, DRAW-6A): the open faces of
## one side in one layer that share a colour and a flag drawn as one quad, laid out greedily
## (rows along the first other axis, then grown along the second). The same surface and
## colours, a fraction of the triangles (a wall panel 1,280 → ~300). `shape_only` merges
## every open face whatever its colour and flag: a caster for the sun's shadow (DRAW-6C),
## which draws no colour. The world shader's heat sway moves each corner by its own row, so
## in the heat Props draws the unmerged mesh (PropMeshes). The contour comes after the faces, as `contour` says (see
## build_mesh); a caster has none.
func build_merged_mesh(shape_only := false, contour := VoxelContour.LONG) -> ArrayMesh:
	return merged_faces(shape_only, contour).to_mesh()


## The faces of build_merged_mesh, not a mesh yet: a worker thread may lay them out (PropMeshes.ready), as it reads
## only this model, which nobody changes once it is drawn, and ChunkMesher.face_table, made before.
func merged_faces(shape_only := false, contour := VoxelContour.LONG) -> MeshBuffers:
	var faces := ChunkMesher.face_table()
	var buf := MeshBuffers.new()
	var zero_uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var no_tiles := float(ChunkMesher.NO_TILES)
	var shade := VoxelShade.new(self) if creases != VoxelShade.NONE and not shape_only else null
	for d in 6:
		var dir: Vector3i = ChunkMesher.DIRS[d]
		var a := d / 2
		var u := 1 if a == 0 else 0
		var v := 1 if a == 2 else 2
		# Layer along the side's axis -> {Vector2i(u, v): Color with the flag in its alpha}.
		var layers := {}
		for key in voxels:
			var p: Vector3i = key
			if shape_only and glass.has(p):
				# Glass casts no shadow: the sun comes in.
				continue
			if _hidden(p, dir):
				continue
			var col: Color = voxels[p]
			var flag := _flag(p)
			if dir == Vector3i.UP and capped.has(p):
				col = Color(col.r * ChunkMesher.CAP_SHADE.r, col.g * ChunkMesher.CAP_SHADE.g, col.b * ChunkMesher.CAP_SHADE.b)
			col.a = flag
			if shape_only:
				col = Color(0.5, 0.5, 0.5, 0.0)
			if not layers.has(p[a]):
				layers[p[a]] = {}
			layers[p[a]][Vector2i(p[u], p[v])] = col
		var face: Dictionary = faces[d]
		for layer: int in layers:
			var cells: Dictionary = layers[layer]
			if not boards.is_empty() and not shape_only:
				var on_board := VoxelBoards.of(cells, boards)
				for at: Vector2i in on_board:
					# (Faces merge by their board too: it goes over the flag.)
					cells[at].a += BOARD_OVER * on_board[at]
			if shade != null:
				# (After the boards, which go by the wood's own colours.)
				shade.darken(cells, d, layer, glowing)
			var order: Array = cells.keys()
			# Rows by v, then along u: each quad starts at its lowest corner.
			order.sort_custom(func(m: Vector2i, n: Vector2i) -> bool: return m.y < n.y or (m.y == n.y and m.x < n.x))
			for start: Vector2i in order:
				if not cells.has(start):
					continue
				var col: Color = cells[start]
				var w := 1
				while cells.get(start + Vector2i(w, 0)) == col:
					w += 1
				var h := 1
				var grows := true
				while grows:
					for i in w:
						if cells.get(start + Vector2i(i, h)) != col:
							grows = false
							break
					if grows:
						h += 1
				for j in h:
					for i in w:
						cells.erase(start + Vector2i(i, j))
				var base := Vector3.ZERO
				base[a] = layer
				base[u] = start.x
				base[v] = start.y
				var size := Vector3.ONE
				size[u] = w
				size[v] = h
				var pts := []
				for c: Vector3 in face.corners:
					pts.append(base + c * size)
				var flag := int(col.a) % BOARD_OVER
				col.a = VoxelBoards.alpha(int(col.a) / BOARD_OVER)
				buf.quad(pts, face.normal, zero_uv, col, Vector2(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, flag), no_tiles))
	if not shape_only:
		VoxelContour.add(self, buf, contour)
	return buf

