extends "res://tools/shot/shot_base.gd"
## What stops a body and the crowns' cells, drawn for a shot (`collide`, `crown_cells`).
## A part of tools/shot.gd (its chain of parts is told there).


## On the felled clearing: berry bushes by the player, the things lying nearest picked
## up, a bush picked, some blocks dug, and the character a little tired and hungry.
## Draws what stops a body round the player on the ground over everything (`collide`): the
## parts of cells at the feet's level that stop a body red (a texel of the pictures each),
## the player's body (Body.HALF_WIDTH, HALF_DEPTH) blue.
func _draw_collision() -> void:
	if is_instance_valid(_collision):
		_collision.queue_free()
	var w = main.world
	var body = main.player.body
	var p: Vector3 = main.player.position / CELL
	var y := floori(p.y + 0.001)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	var lift := y * CELL + 0.03
	for z in range(floori(p.z) - 40, floori(p.z) + 8):
		for x in range(floori(p.x) - 6, floori(p.x) + 7):
			for j in n:
				for i in n:
					var u := float(i) / n
					var v := float(j) / n
					if not _stops(w, x, y, z, i, j, n):
						continue
					# Only the edge of what stops: the drawing shows through.
					if _stops(w, x, y, z, i - 1, j, n) and _stops(w, x, y, z, i + 1, j, n) \
							and _stops(w, x, y, z, i, j - 1, n) and _stops(w, x, y, z, i, j + 1, n):
						continue
					var o := Vector3(x + u, 0.0, z + v) * CELL + Vector3(0.0, lift, 0.0)
					_quad(st, o, CELL / n, CELL / n, Color(1.0, 0.1, 0.1, 0.9))
	# The wood: where the middle of the feet cannot be (Body._trunk_touched, _piece_touched).
	_draw_wood(st, w, body, p, lift)
	# The middle of the feet.
	_quad(st, Vector3(main.player.position.x - 0.5 * CELL / n, lift + 0.01, main.player.position.z - 0.5 * CELL / n),
		CELL / n, CELL / n, Color(0.2, 0.5, 1.0, 1.0))
	var hw: float = body.HALF_WIDTH * CELL
	var hd: float = body.HALF_DEPTH * CELL
	var c := Vector3(main.player.position.x, lift + 0.01, main.player.position.z)
	var t := CELL / 8.0
	_quad(st, c + Vector3(-hw, 0, -hd), 2.0 * hw, t, Color(0.2, 0.5, 1.0, 0.9))
	_quad(st, c + Vector3(-hw, 0, hd - t), 2.0 * hw, t, Color(0.2, 0.5, 1.0, 0.9))
	_quad(st, c + Vector3(-hw, 0, -hd), t, 2.0 * hd, Color(0.2, 0.5, 1.0, 0.9))
	_quad(st, c + Vector3(hw - t, 0, -hd), t, 2.0 * hd, Color(0.2, 0.5, 1.0, 0.9))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	# The cursor's shader: sheared as the world is, over everything, its colours from the vertices.
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cursor.gdshader")
	mat.render_priority = 100
	mi.material_override = mat
	# Sheared in the shader: never culled where its box is not.
	mi.extra_cull_margin = 16384.0
	main.world_root.add_child(mi)
	_collision = mi


## Where the middle of the feet at the level of `p` (cells) cannot be for the wood round it, for _draw_collision: the
## edge of those texels (orange; the pictures' texels, sampled), by a tree's trunk, a stump or a broken trunk
## (Body._trunk_touched) and by a log or a fallen trunk (Body._piece_touched), so the wood shows alike whichever way
## Body holds a body off it.
func _draw_wood(st: SurfaceTool, w, body, p: Vector3, lift: float) -> void:
	var n := 8
	var x0 := floori(p.x) - 12
	var z0 := floori(p.z) - 40
	var nx := 25 * n
	var nz := 48 * n
	# The cells near wood: a trunk's round its column, a lying piece's as far as it lies.
	var near := {}
	for col: Vector2i in w.trees:
		if col.x < x0 - 10 or col.x > x0 + 35 or col.y < z0 - 10 or col.y > z0 + 58:
			continue
		var r := 9 if w.tree_pieces.has(col) else 3
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				near[col + Vector2i(dx, dz)] = true
	var held := PackedByteArray()
	held.resize(nx * nz)
	for j in nz:
		for i in nx:
			if not near.has(Vector2i(x0 + i / n, z0 + j / n)):
				continue
			var q := Vector3(x0 + (i + 0.5) / n, p.y, z0 + (j + 0.5) / n)
			if body._trunk_touched(q) or (not w.tree_pieces.is_empty() and body._piece_touched(q)):
				held[j * nx + i] = 1
	var orange := Color(1.0, 0.55, 0.05, 0.95)
	for j in range(1, nz - 1):
		for i in range(1, nx - 1):
			var k := j * nx + i
			if held[k] == 0 or held[k - 1] + held[k + 1] + held[k - nx] + held[k + nx] == 4:
				continue
			_quad(st, Vector3(x0 + float(i) / n, 0.0, z0 + float(j) / n) * CELL + Vector3(0.0, lift, 0.0), CELL / n,
				CELL / n, orange)


## The cells of the crowns round `p` (cells) drawn over everything (`crown_cells`): each leaf cell's faces toward the
## sky and the camera where no leaf cell is beside them, a faint green, so the cells the server grows a crown in
## (Growth: what shelters, what the cursor and the birds find) show against the crown drawn in 3D.
func _draw_crown_cells() -> void:
	if is_instance_valid(_crowns):
		_crowns.queue_free()
	var w = main.world
	var p: Vector3 = main.player.position / CELL
	var up: Vector2 = PixelView.up
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.2, 1.0, 0.35, 0.22)
	var c := CELL
	for z in range(floori(p.z) - 44, floori(p.z) + 10):
		for x in range(floori(p.x) - 14, floori(p.x) + 15):
			var bits: int = w.leaf_col(x, z)
			while bits != 0:
				var bit := bits & -bits
				bits ^= bit
				var y: int = w.level_of(bit)
				var o := Vector3(x, y, z) * c
				if w.get_cell(x, y + 1, z) != Mat.LEAVES:
					_tri(st, o + Vector3(0, c, 0), o + Vector3(c, c, 0), o + Vector3(c, c, c), green)
					_tri(st, o + Vector3(0, c, 0), o + Vector3(c, c, c), o + Vector3(0, c, c), green)
				for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if Vector2(side).dot(up) >= 0.0 or w.get_cell(x + side.x, y, z + side.y) == Mat.LEAVES:
						continue
					# The face on that side, upright.
					var a := o + Vector3(0.5 + 0.5 * side.x - 0.5 * side.y, 0.0, 0.5 + 0.5 * side.y + 0.5 * side.x) * c
					var b := o + Vector3(0.5 + 0.5 * side.x + 0.5 * side.y, 0.0, 0.5 + 0.5 * side.y - 0.5 * side.x) * c
					_tri(st, a, b, b + Vector3(0, c, 0), green)
					_tri(st, a, b + Vector3(0, c, 0), a + Vector3(0, c, 0), green)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cursor.gdshader")
	mat.render_priority = 99
	mi.material_override = mat
	mi.extra_cull_margin = 16384.0
	main.world_root.add_child(mi)
	_crowns = mi


## A line from `a` to `b` (world units) one texel of the pictures wide, of texel squares.
func _line(st: SurfaceTool, a: Vector3, b: Vector3, c: Color) -> void:
	var t := CELL / 8.0
	var steps := maxi(1, ceili(a.distance_to(b) / t))
	for i in steps + 1:
		var q := a.lerp(b, float(i) / steps)
		_quad(st, q - Vector3(t * 0.5, 0.0, t * 0.5), t, t, c)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	for q: Vector3 in [a, b, c]:
		st.add_vertex(q)


## Whether texel i, j (of n a cell's side, may lie in the cells beside) of cell x, y, z stops a body.
func _stops(w, x: int, y: int, z: int, i: int, j: int, n: int) -> bool:
	x += floori(float(i) / n)
	z += floori(float(j) / n)
	var u := float(posmod(i, n)) / n
	var v := float(posmod(j, n)) / n
	return w.blocks_part(x, y, z, u + 0.01, u + 1.0 / n - 0.01, v + 0.01, v + 1.0 / n - 0.01)


func _quad(st: SurfaceTool, o: Vector3, sx: float, sz: float, c: Color) -> void:
	st.set_color(c)
	for q: Vector3 in [o, o + Vector3(sx, 0, 0), o + Vector3(0, 0, sz), o + Vector3(sx, 0, 0), o + Vector3(sx, 0, sz), o + Vector3(0, 0, sz)]:
		st.add_vertex(q)
