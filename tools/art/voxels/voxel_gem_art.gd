extends RefCounted
## The voxel models of the coloured gems' druses (resources/caves, the gem caves): crystals grown out of a
## little heap of dark rubble, each gem in its own habit after the user's reference of 2026-12-20
## (cloeverden-builds/caves/crystal-druses/references): amethyst in pointed prisms, emerald in thick six-sided
## ones, topaz in stubby blocks, ruby in a stand of columns, turquoise in rounded lumps. ChunkMesher draws one of
## them in place of each druse cell's cube (the material's `models`, ModelCells); a piece of each lies on the ground
## (PIECES), the rock crystal's too. Drawn for tools/art/make_models.gd; not loaded by the game.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Each gem's shades from the shine to the crevices between its crystals, as the reference has them.
const SHADES := {
	"amethyst": ["ffe8e0", "ffb3d5", "b569d8", "7b4fad", "463878", "2e2452"],
	"emerald": ["e7ffed", "65d79f", "3da17f", "296b7e", "12373a", "0d2829"],
	"topaz": ["ffffc2", "eccb6a", "d5a753", "aa6a54", "863c72", "4a2338"],
	"ruby": ["ffe8f8", "ff91b4", "e04faf", "ac2787", "6e1c60", "431040"],
	"turquoise": ["fffffc", "7de8de", "3eb8c0", "4588b8", "4960a8", "443672"],
	"crystal": ["ffffff", "e6e4f2", "c4c0d8", "9c98b4", "605c7a", "403a56"],
}
## How much of them the model takes, the shine's apart: the game adds its own light to a voxel that glows (VOXEL_GLOW in
## world.gdshader), and the light ones ran to white.
const TONED := 0.84
const RUBBLE := Color8(58, 46, 54)
const RUBBLE_LIGHT := Color8(84, 68, 76)

## The light the facets are shaded by: how much of it comes from above, and to an upright facet how much from every
## side and how much from the left of the one who looks at it (`_lit`).
const FROM_ABOVE := 0.68
const FROM_ALL := 0.32
const FROM_LEFT := 0.36
## How much lighter and darker the sides of a four-sided block are than that.
const BLOCK := 0.3
## How much darker each gem's facets are than the light alone makes them, the share of their spots a step lighter or
## darker (the grain of the stone), and how lit a facet must be for its edge to shine white.
const DEPTH := {"amethyst": [0.2, 0.2, 0.42], "emerald": [0.02, 0.12, 0.72], "topaz": [0.16, 0.06, 0.62],
	"ruby": [0.14, 0.1, 0.55], "turquoise": [0.12, 0.05, 0.76], "crystal": [0.05, 0.06, 0.6]}

## The druses by their model's name: their crystals, each
## [foot (voxels from the middle, the floor at 0), the way it leans (x, z a voxel up), length, radius, sides, turn (degrees),
## tip, waist].
## A tip is how steeply its facets close (1: 45 degrees; more is sharper) and the radius left flat at the top; the waist is
## the radius at the foot (0: as wide as the body).
const DRUSES := {
	"amethyst_druse_1": [
		[Vector3(1.0, 0, -1.5), Vector2(0.55, -0.05), 17.0, 3.3, 6, 0.0, Vector2(2.4, 0.0), 0.0],
		[Vector3(-1.5, 0, -0.5), Vector2(-0.9, 0.0), 11.5, 3.0, 6, 30.0, Vector2(0.9, 1.7), 0.0],
		[Vector3(3.0, 0, 2.5), Vector2(0.6, 0.3), 6.5, 1.9, 6, 0.0, Vector2(2.0, 0.0), 0.0],
		[Vector3(-1.0, 0, 3.0), Vector2(0.1, 0.4), 5.0, 2.4, 6, 20.0, Vector2(0.9, 0.9), 0.0],
		[Vector3(-4.5, 0, 3.0), Vector2(-0.3, 0.3), 3.5, 1.5, 6, 0.0, Vector2(1.0, 0.4), 0.0]],
	"amethyst_druse_2": [
		[Vector3(-0.5, 0, -1.0), Vector2(-0.08, -0.1), 15.0, 3.1, 6, 15.0, Vector2(2.2, 0.0), 0.0],
		[Vector3(2.0, 0, 0.0), Vector2(0.85, 0.1), 10.5, 2.5, 6, 0.0, Vector2(2.0, 0.0), 0.0],
		[Vector3(-2.5, 0, 1.0), Vector2(-0.8, 0.25), 9.0, 2.3, 6, 25.0, Vector2(1.8, 0.0), 0.0],
		[Vector3(1.0, 0, 3.5), Vector2(0.2, 0.6), 6.0, 1.9, 6, 0.0, Vector2(1.8, 0.0), 0.0],
		[Vector3(0.5, 0, -3.5), Vector2(0.3, -0.7), 7.0, 1.9, 6, 0.0, Vector2(1.8, 0.0), 0.0]],
	"amethyst_druse_3": [
		[Vector3(0.0, 0, 0.0), Vector2(0.12, 0.05), 10.0, 2.7, 6, 5.0, Vector2(1.8, 0.0), 0.0],
		[Vector3(-3.0, 0, -0.5), Vector2(-0.6, -0.1), 8.5, 2.2, 6, 20.0, Vector2(1.8, 0.0), 0.0],
		[Vector3(3.0, 0, 1.0), Vector2(0.7, 0.2), 7.5, 2.0, 6, 0.0, Vector2(1.8, 0.0), 0.0],
		[Vector3(-1.0, 0, 3.0), Vector2(-0.2, 0.6), 6.0, 2.0, 6, 0.0, Vector2(1.6, 0.0), 0.0],
		[Vector3(1.5, 0, -3.0), Vector2(0.3, -0.6), 7.5, 2.1, 6, 10.0, Vector2(1.8, 0.0), 0.0]],
	"emerald_druse_1": [
		[Vector3(0.0, 0, -2.0), Vector2(0.04, -0.1), 13.0, 3.8, 6, 20.0, Vector2(0.8, 2.0), 0.0],
		[Vector3(-2.0, 0, 0.0), Vector2(-0.95, 0.1), 9.5, 2.4, 6, 0.0, Vector2(0.9, 1.0), 0.0],
		[Vector3(2.0, 0, 0.0), Vector2(0.95, 0.1), 9.5, 2.4, 6, 30.0, Vector2(0.9, 1.0), 0.0],
		[Vector3(-1.0, 0, 3.0), Vector2(0.4, 0.3), 7.0, 1.9, 6, 10.0, Vector2(0.9, 0.7), 0.0],
		[Vector3(-4.0, 0, 3.0), Vector2(-0.7, 0.4), 5.0, 1.7, 6, 0.0, Vector2(1.0, 0.6), 0.0],
		[Vector3(3.5, 0, 3.0), Vector2(0.8, 0.4), 5.0, 1.6, 6, 0.0, Vector2(1.0, 0.6), 0.0]],
	"emerald_druse_2": [
		[Vector3(-2.5, 0, -1.0), Vector2(-0.25, -0.05), 12.5, 3.2, 6, 10.0, Vector2(0.8, 1.7), 0.0],
		[Vector3(2.5, 0, -0.5), Vector2(0.4, 0.0), 10.0, 3.0, 6, 25.0, Vector2(0.8, 1.6), 0.0],
		[Vector3(0.0, 0, 3.0), Vector2(0.05, 0.45), 6.5, 2.2, 6, 0.0, Vector2(0.9, 0.9), 0.0],
		[Vector3(0.0, 0, -3.5), Vector2(0.1, -0.6), 7.5, 2.2, 6, 20.0, Vector2(0.9, 0.9), 0.0],
		[Vector3(4.5, 0, 3.0), Vector2(0.5, 0.4), 3.5, 1.5, 6, 0.0, Vector2(1.0, 0.5), 0.0]],
	"emerald_druse_3": [
		[Vector3(0.0, 0, 0.0), Vector2(0.1, 0.0), 9.0, 3.4, 6, 0.0, Vector2(0.8, 1.8), 0.0],
		[Vector3(-2.5, 0, 1.0), Vector2(-0.9, 0.3), 8.0, 2.2, 6, 0.0, Vector2(0.9, 0.9), 0.0],
		[Vector3(2.5, 0, -1.0), Vector2(0.9, -0.3), 8.5, 2.3, 6, 15.0, Vector2(0.9, 0.9), 0.0],
		[Vector3(1.5, 0, 3.0), Vector2(0.4, 0.8), 6.0, 1.9, 6, 0.0, Vector2(0.9, 0.7), 0.0],
		[Vector3(-1.5, 0, -3.0), Vector2(-0.4, -0.8), 6.5, 2.0, 6, 0.0, Vector2(0.9, 0.7), 0.0]],
	"topaz_druse_1": [
		[Vector3(-1.5, 0, -1.0), Vector2(-0.75, -0.05), 11.5, 3.2, 4, 40.0, Vector2(1.0, 1.3), 0.0],
		[Vector3(2.5, 0, -0.5), Vector2(0.75, 0.0), 12.0, 4.2, 4, 30.0, Vector2(0.9, 2.0), 0.0],
		[Vector3(-0.5, 0, 2.5), Vector2(-0.1, 0.25), 6.5, 2.6, 4, 55.0, Vector2(0.9, 1.2), 0.0],
		[Vector3(-5.0, 0, 2.0), Vector2(-0.4, 0.2), 4.5, 1.9, 4, 20.0, Vector2(0.9, 0.9), 0.0]],
	"topaz_druse_2": [
		[Vector3(0.0, 0, -1.0), Vector2(0.12, -0.1), 11.5, 4.0, 4, 50.0, Vector2(1.0, 1.7), 0.0],
		[Vector3(-3.5, 0, 1.0), Vector2(-0.6, 0.2), 7.5, 2.6, 4, 25.0, Vector2(0.9, 1.2), 0.0],
		[Vector3(3.5, 0, 1.5), Vector2(0.6, 0.35), 7.0, 2.4, 4, 60.0, Vector2(0.9, 1.1), 0.0],
		[Vector3(-0.5, 0, 4.0), Vector2(0.0, 0.3), 3.5, 1.8, 4, 40.0, Vector2(0.9, 0.8), 0.0]],
	"topaz_druse_3": [
		[Vector3(-2.0, 0, 0.0), Vector2(-0.35, 0.05), 8.5, 3.2, 4, 35.0, Vector2(1.0, 1.4), 0.0],
		[Vector3(2.5, 0, 0.5), Vector2(0.5, 0.15), 8.0, 3.0, 4, 60.0, Vector2(0.9, 1.4), 0.0],
		[Vector3(0.5, 0, -3.0), Vector2(0.1, -0.5), 8.0, 2.7, 4, 45.0, Vector2(0.9, 1.2), 0.0],
		[Vector3(0.0, 0, 3.5), Vector2(0.1, 0.4), 4.0, 2.0, 4, 20.0, Vector2(0.9, 0.9), 0.0]],
	"ruby_druse_1": [
		[Vector3(-4.0, 0, -1.0), Vector2(-0.03, 0.0), 12.0, 2.4, 6, 0.0, Vector2(0.7, 1.4), 0.0],
		[Vector3(0.5, 0, -2.0), Vector2(0.0, 0.0), 14.0, 2.7, 6, 30.0, Vector2(0.7, 1.5), 0.0],
		[Vector3(5.0, 0, -1.5), Vector2(0.03, 0.0), 12.5, 2.3, 6, 10.0, Vector2(0.7, 1.2), 0.0],
		[Vector3(-1.5, 0, 2.5), Vector2(0.0, 0.05), 8.0, 2.2, 6, 20.0, Vector2(0.7, 1.2), 0.0],
		[Vector3(3.5, 0, 2.5), Vector2(0.05, 0.05), 9.0, 2.2, 6, 0.0, Vector2(0.7, 1.2), 0.0],
		[Vector3(-4.5, 0, 4.0), Vector2(0.0, 0.2), 2.5, 1.5, 6, 0.0, Vector2(0.9, 0.6), 0.0],
		[Vector3(1.0, 0, 5.0), Vector2(0.0, 0.2), 2.5, 1.2, 6, 0.0, Vector2(0.9, 0.6), 0.0]],
	"ruby_druse_2": [
		[Vector3(-2.5, 0, -1.5), Vector2(-0.05, 0.0), 14.0, 2.6, 6, 10.0, Vector2(0.7, 1.4), 0.0],
		[Vector3(2.5, 0, -2.0), Vector2(0.05, 0.0), 10.5, 2.5, 6, 25.0, Vector2(0.7, 1.4), 0.0],
		[Vector3(0.5, 0, 2.0), Vector2(0.0, 0.05), 11.0, 2.4, 6, 0.0, Vector2(0.7, 1.3), 0.0],
		[Vector3(-4.5, 0, 2.5), Vector2(-0.05, 0.05), 6.5, 2.0, 6, 0.0, Vector2(0.7, 1.1), 0.0],
		[Vector3(5.0, 0, 2.0), Vector2(0.05, 0.05), 5.5, 1.9, 6, 15.0, Vector2(0.7, 1.0), 0.0]],
	"ruby_druse_3": [
		[Vector3(0.0, 0, -0.5), Vector2(0.0, 0.0), 9.5, 2.9, 6, 0.0, Vector2(0.7, 1.6), 0.0],
		[Vector3(-4.5, 0, 0.5), Vector2(-0.05, 0.0), 7.0, 2.3, 6, 20.0, Vector2(0.7, 1.3), 0.0],
		[Vector3(4.0, 0, 1.0), Vector2(0.05, 0.0), 8.0, 2.2, 6, 10.0, Vector2(0.7, 1.2), 0.0],
		[Vector3(-1.0, 0, 4.0), Vector2(0.0, 0.05), 5.0, 2.1, 6, 0.0, Vector2(0.7, 1.1), 0.0],
		[Vector3(1.0, 0, -4.5), Vector2(0.0, -0.05), 6.5, 2.1, 6, 0.0, Vector2(0.7, 1.1), 0.0]],
	"turquoise_druse_1": [
		[Vector3(0.5, 0, -2.0), Vector2(0.1, 0.0), 10.5, 6.4, 6, 8.0, Vector2(0.9, 2.2), 5.0],
		[Vector3(-5.0, 0, 3.0), Vector2(-0.1, 0.1), 5.0, 3.4, 5, 0.0, Vector2(0.8, 1.5), 2.6],
		[Vector3(5.0, 0, 3.0), Vector2(0.1, 0.1), 6.0, 3.4, 5, 30.0, Vector2(0.8, 1.5), 2.6],
		[Vector3(0.0, 0, 4.5), Vector2(0.0, 0.1), 3.0, 1.7, 5, 0.0, Vector2(0.8, 0.8), 1.2]],
	"turquoise_druse_2": [
		[Vector3(-3.0, 0, -1.0), Vector2(-0.1, 0.0), 9.0, 4.8, 6, 20.0, Vector2(0.9, 1.9), 3.8],
		[Vector3(4.0, 0, 0.0), Vector2(0.1, 0.0), 7.0, 4.0, 5, 10.0, Vector2(0.9, 1.6), 3.2],
		[Vector3(-0.5, 0, 4.0), Vector2(0.0, 0.1), 4.5, 2.7, 5, 0.0, Vector2(0.8, 1.2), 2.0],
		[Vector3(1.0, 0, -5.0), Vector2(0.0, -0.1), 5.0, 2.6, 5, 40.0, Vector2(0.8, 1.2), 2.0]],
	"turquoise_druse_3": [
		[Vector3(0.0, 0, -0.5), Vector2(-0.05, 0.0), 7.5, 5.4, 6, 25.0, Vector2(0.8, 2.4), 4.2],
		[Vector3(5.0, 0, 3.0), Vector2(0.1, 0.1), 4.5, 2.6, 5, 0.0, Vector2(0.8, 1.2), 2.0],
		[Vector3(-4.5, 0, 4.0), Vector2(-0.1, 0.1), 3.5, 2.2, 5, 20.0, Vector2(0.8, 1.0), 1.7],
		[Vector3(-4.0, 0, -4.0), Vector2(-0.1, -0.1), 5.0, 2.7, 5, 0.0, Vector2(0.8, 1.2), 2.0]],
}

## The pieces broken off that lie on the ground, by the item's `model`: their crystals as in DRUSES, lying down.
const PIECES := {
	"amethyst": [
		[Vector3(-2.2, 1.6, 0.2), Vector2(14.0, 1.5), 6.6, 1.7, 6, 0.0, Vector2(1.7, 0.0), 0.0],
		[Vector3(-0.4, 1.0, 1.6), Vector2(-3.0, 1.6), 3.6, 1.2, 6, 0.0, Vector2(1.5, 0.0), 0.0]],
	"emerald": [
		[Vector3(-1.8, 1.8, 0.0), Vector2(14.0, 2.0), 5.4, 1.9, 6, 30.0, Vector2(0.8, 1.0), 0.0],
		[Vector3(-1.2, 1.0, 1.4), Vector2(2.0, 2.5), 3.0, 1.2, 6, 0.0, Vector2(0.9, 0.6), 0.0]],
	"topaz": [
		[Vector3(-1.6, 1.6, 0.0), Vector2(9.0, 1.0), 4.6, 1.8, 4, 75.0, Vector2(1.0, 0.8), 0.0],
		[Vector3(-1.4, 1.0, 1.6), Vector2(-3.0, 1.6), 2.0, 1.1, 4, 75.0, Vector2(0.9, 0.5), 0.0]],
	"ruby": [
		[Vector3(-2.4, 1.6, -0.4), Vector2(16.0, 1.0), 6.4, 1.6, 6, 30.0, Vector2(0.7, 0.9), 0.0],
		[Vector3(-1.4, 1.1, 1.4), Vector2(9.0, 3.0), 4.0, 1.2, 6, 0.0, Vector2(0.7, 0.7), 0.0]],
	"turquoise": [
		[Vector3(-0.4, 0.4, 0.0), Vector2(0.2, 0.0), 3.4, 2.9, 6, 10.0, Vector2(0.9, 1.4), 2.3],
		[Vector3(2.2, 0.0, 1.2), Vector2(0.3, 0.2), 2.2, 1.6, 5, 0.0, Vector2(0.9, 0.8), 1.2]],
	"crystal": [
		[Vector3(-2.6, 1.6, 0.0), Vector2(14.0, 1.0), 7.0, 1.6, 6, 0.0, Vector2(1.7, 0.0), 0.0],
		[Vector3(-0.8, 1.0, 1.4), Vector2(2.4, 2.0), 3.6, 1.1, 6, 0.0, Vector2(1.5, 0.0), 0.0]],
}


## The druse `name` (DRUSES), centred on the middle of its cell, the floor at 0; null for none. It glows (its rubble does
## not).
static func druse(name: String) -> VoxelModel:
	if not DRUSES.has(name):
		return null
	var m := _grown(DRUSES[name], name.get_slice("_", 0), true)
	_rubble(m)
	return m


## The piece `name` (PIECES) lying on the ground, centred on the origin; null for none.
static func piece(name: String) -> VoxelModel:
	return _grown(PIECES[name], name, false) if PIECES.has(name) else null


## The crystals `crystals` (see DRUSES) of gem `gem` grown into one model: a druse's glowing, with dark crevices between
## them (`rooted`), or a piece's.
static func _grown(crystals: Array, gem: String, rooted: bool) -> VoxelModel:
	var shades: Array[Color] = []
	for h: String in SHADES[gem]:
		var c := Color.html(h)
		shades.append(c if shades.is_empty() else Color(c.r * TONED, c.g * TONED, c.b * TONED))
	var m := VoxelModel.new()
	# Which crystal each voxel is of, and its shade.
	var of := {}
	var tone := {}
	for k in crystals.size():
		_crystal(crystals[k], k, DEPTH[gem], of, tone)
	for p: Vector3i in of:
		m.set_voxel(p, shades[_creased(p, of, tone) if rooted else int(tone[p].x)], false, rooted)
	return m


## One crystal `c` (see DRUSES), number `k`, put into `of` and `tone`: a prism of `sides` flat sides closing to its tip.
## Where two crystals meet the one a voxel lies deeper in keeps it.
static func _crystal(c: Array, k: int, depth: Array, of: Dictionary, tone: Dictionary) -> void:
	var foot: Vector3 = c[0]
	var lean: Vector2 = c[1]
	var length: float = c[2]
	var radius: float = c[3]
	var sides: int = c[4]
	var turn := deg_to_rad(c[5])
	var tip: Vector2 = c[6]
	var waist: float = c[7]
	var axis := Vector3(lean.x, 1.0, lean.y).normalized()
	# The sides counted round from the same way whatever the lean.
	var right := (Vector3.RIGHT - axis * axis.x).normalized()
	var front := right.cross(axis).normalized()
	# The planes that bound it: [the way out, how far from the foot, how lit].
	var planes: Array = []
	for i in sides:
		var a := turn + TAU * i / sides
		var out := right * cos(a) + front * sin(a)
		# The sides of a block are all alike to `_lit`: every other one is in the shade.
		var more := 0.0 if sides != 4 else (BLOCK if i % 2 == 0 else -BLOCK)
		planes.append([out, radius, _lit(out) + more])
		# The facet of the tip over that side: it closes to `tip.y` from the axis at the top.
		var n := (out * tip.x + axis).normalized()
		planes.append([n, n.dot(axis * length + out * tip.y), _lit(n) + more])
		if waist > 0.0:
			var low := (out - axis * 0.45).normalized()
			planes.append([low, low.dot(out * waist), _lit(low) + more])
	planes.append([axis, length, _lit(axis)])
	var reach := ceili(length + radius) + 1
	for y in range(0, reach):
		for z in range(-reach, reach):
			for x in range(-reach, reach):
				var p := Vector3i(x, y, z)
				var v := Vector3(x + 0.5, y + 0.5, z + 0.5) - foot
				var most := -INF
				var next := -INF
				var lit := 0.0
				var beside := 0.0
				for pl: Array in planes:
					var d: float = v.dot(pl[0]) - pl[1]
					if d > most:
						next = most
						beside = lit
						most = d
						lit = pl[2]
					elif d > next:
						next = d
						beside = pl[2]
				if most > 0.0 or v.dot(axis) < -radius:
					continue
				if of.has(p) and tone[p].y >= -most:
					continue
				of[p] = k
				var up := v.dot(axis)
				# The grain: spots two voxels long along the crystal.
				var spot := posmod(hash(Vector3i(roundi(v.dot(right)), roundi(v.dot(front)), floori(up / 2.0)) + Vector3i(k * 17, 0, 0)), 1000) / 1000.0
				var grain := 0 if spot > depth[1] else (1 if spot > depth[1] * 0.5 else -1)
				tone[p] = Vector2(_shade(lit, beside, most - next, depth, grain, up > length * 0.55), -most)


## The shade (0 the brightest) of a voxel on a facet `lit` so much, the next facet lit `beside`, `gap` nearer to it than to
## the edge between the two: less the stone's darkening, a `grain` lighter or darker. The edge toward a facet as lit or
## darker is a step brighter, on a facet lit enough white in the crystal's upper half (`high`).
static func _shade(lit: float, beside: float, gap: float, depth: Array, grain: int, high: bool) -> int:
	var a := lit - float(depth[0])
	var b := beside - float(depth[0])
	var s := _step(a)
	if gap < 0.55 and a >= b and b > -0.2:
		return 0 if high and a > float(depth[2]) else maxi(s - 1, 1)
	return clampi(s + grain, 1, 4)


## How lit a facet facing `n` is. The camera turns and the druses stand turned by quarters, so the light is the same from
## each of the four sides: whoever looks from the south, west, north or east has the facets on the left of a crystal's
## front lit and those on its right in the shade.
static func _lit(n: Vector3) -> float:
	var side := Vector2(n.x, n.z).length()
	return n.y * FROM_ABOVE + side * (FROM_ALL - FROM_LEFT * sin(4.0 * atan2(n.x, n.z)))


static func _step(a: float) -> int:
	return 1 if a > 0.6 else (2 if a > 0.28 else (3 if a > -0.15 else 4))


## The shade of voxel `p` darkened where another crystal comes out just before it: the crevice between the two.
static func _creased(p: Vector3i, of: Dictionary, tone: Dictionary) -> int:
	var k: int = of[p]
	var s := int(tone[p].x)
	for d: Vector3i in [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, -1)]:
		for h: int in [0, -1]:
			var q := p + d + Vector3i(0, h, 0)
			if of.has(q) and of[q] != k:
				return mini(maxi(s + 2, 4), 5)
	return s


## A low heap of dark rubble round the crystals' foot, a voxel high, with gaps.
static func _rubble(m: VoxelModel) -> void:
	for z in range(-6, 6):
		for x in range(-7, 7):
			var p := Vector3i(x, 0, z)
			if m.voxels.has(p) or x * x * 0.6 + z * z >= 24.0 or posmod(x * 7 + z * 13, 5) == 0:
				continue
			m.set_voxel(p, RUBBLE_LIGHT if posmod(x + z, 3) != 0 else RUBBLE)
