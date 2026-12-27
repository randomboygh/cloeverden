extends RefCounted
## The view in layers (setting «Вид в пещере» → «слои»): under a roof, in a ravine or
## behind a hill, what stands in front of the player at and above their feet (the one
## quarter of a side view) is dithered away layer by layer instead of cut off, by
## vertical slices one cell thick across the way the camera looks and by levels over
## their head, the less of the two; behind them (past the slices the cut is moved back by) all stays. The first layers keep a share of their texels (density), the next ones fewer
## and fewer until none. The shaders do it (layer_alpha in common.gdshaderinc, globals
## layer_view, layer_fade, layer_density, set by ChunkStreamer.update_cut); this mirrors
## it for picking cells (Controls.pick passes through what is mostly gone). The steps the test settings choose from:
## Choices.LAYER_FIRSTS and on.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const Mat := preload("res://src/shared/content/materials.gd")


## How much of the `i`th layer is drawn (as layer_alpha in common.gdshaderinc).
static func layer_share(i: int, first: int, stretch: int, density: float) -> float:
	if i < 1:
		return 1.0
	if i <= first:
		return density
	return density * clampf(1.0 - float(i - first) / maxf(stretch, 1.0), 0.0, 1.0)


## How many slices in front of the player's own (feet in cell `base`) `cell` is, toward the camera; 0 or less, not in
## front of them (as layer_front in common.gdshaderinc).
static func front_of(cell: Vector3i, base: Vector3i) -> int:
	var up := PixelView.up
	var way := -up / maxf(maxf(absf(up.x), absf(up.y)), 0.001)
	return roundi((cell.x - base.x) * way.x + (cell.z - base.z) * way.y)


## How much of `cell` is drawn with the player's feet in cell `base`, by `fade`
## (front first, front stretch, above first, above stretch) and `density`.
## The quarter starts `line` levels over the feet (Choices.LAYER_LINES) and `back` slices
## behind the player (Choices.LAYER_BACKS).
static func share(cell: Vector3i, base: Vector3i, fade: Vector4i, density: float, line := 0, back := 0) -> float:
	var front := front_of(cell, base) + back
	var above := cell.y - base.y - line + 1
	# Only the quarter in front of the cut and at or above the line thins out.
	if front < 1 or above < 1:
		return 1.0
	return minf(layer_share(front, fade.x, fade.y, density), layer_share(above, fade.z, fade.w, density))


## The ceiling the finger is on when it meets the top of `cell`, covered by rock the layers have thinned out: a dark slice
## shows there, over the wall at the back of a hollow (Controls.pick_work). It is the rock over the first open cell from
## `cell` toward the eye, no more than `reach` cells on and up; null for none (rock all the way, or the open sky).
static func ceiling_at(w, cell: Vector3i, reach: int) -> Variant:
	var way := -PixelView.up / maxf(maxf(absf(PixelView.up.x), absf(PixelView.up.y)), 0.001)
	var toward := Vector3i(roundi(way.x), 0, roundi(way.y))
	var at := cell
	for _on in reach:
		at += toward
		if w.is_solid(at.x, at.y, at.z):
			continue
		for _up in reach:
			at.y += 1
			var m: int = w.get_cell(at.x, at.y, at.z)
			if Mat.is_solid(m):
				return at if Mat.is_roof(m) else null
		return null
	return null
