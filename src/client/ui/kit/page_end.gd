extends RefCounted
## The room a page of a window has under its last line (UI kit, WordsEdge), for a window as tall as its tallest page.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const WordsEdge := preload("res://src/client/ui/kit/words_edge.gd")


## The room page `page` that ends a panel is still to get under its last line once it is shown: none where it ends with
## something framed, or has it already.
static func lacks(page: Container) -> float:
	var low: Array[Container] = []
	WordsEdge.lowest(page, null, low)
	if low.is_empty():
		return 0.0
	var under := WordsEdge.ROOMS[1]
	if low[0].has_meta(under) and low[0].get_meta(under).visible:
		return 0.0
	return maxf(UiStyle.BAR_GAP, low[0].get_theme_constant("separation"))
