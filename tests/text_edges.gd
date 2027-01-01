extends RefCounted
## Whether the words of every panel shown keep the kit's one left edge (docs/systems/ui/kit.md «The words' edge»): what has
## a frame of its own (a button, a field, a list's well) reaches the panel's pad, and bare words that begin a line (a
## text, a switch's caption, a picture) stand UiStyle.BAR_GAP further in, all of them alike, and as far from its top and bottom; in a sunken well both stand
## on one edge. A list that ends a panel is looked at as if scrolled to its end, and no panel has more room under its last
## line than the kit gives (a row empty or hidden that still took its gap). Asked by the scene tests at every
## window they open (save_test, `_sweep` and `_frames`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")

## Words so far from the pad are of a second column, or stand under others of their line.
const FAR := 20.0

## A picture for `_rows`: one on top of a panel may reach its pad.
const PICTURE := "(picture)"

## The most room under the words a panel ends with: BAR_GAP, or the gap of its lines where that is larger.
const MOST_UNDER := 8.0

## A sheet of paper (Kit.sheet) is a page of words with bands across it, not a panel of buttons: these draw one.
const PAPER := ["server/server_card.gd"]

## The panels looked at already, by their node and what they showed.
var _seen := {}


## What is wrong in the panels shown under `root` that were not looked at yet: a line each.
func wrong(root: Node) -> Array[String]:
	var out: Array[String] = []
	for p: PanelContainer in root.find_children("*", "PanelContainer", true, false):
		if not p.is_visible_in_tree() or not _framed(p) or _name(p) in PAPER:
			continue
		_look_ends(p, out)
		var words := []
		var frames := []
		_gather(p, p, words, frames)
		if words.is_empty() or frames.is_empty():
			continue
		var mark := hash([p.get_instance_id(), words, frames.size()])
		if _seen.has(mark):
			continue
		_seen[mark] = true
		var pad: float = p.get_theme_stylebox("panel").get_margin(SIDE_LEFT)
		# (The HUD's thin lines are not panels of buttons: words and pictures alone, close to their frame.)
		if pad < UiStyle.TIGHT.x:
			continue
		var room := 0.0 if pad == UiStyle.WELL_PAD else float(UiStyle.BAR_GAP)
		# Only beside something framed that stands at the pad itself do words need the room.
		if not frames.any(func(r: Rect2) -> bool: return absf(r.position.x - pad) < 1.0):
			continue
		for w: Array in words:
			var off: float = w[1] - pad
			if off < FAR and (off < room - 0.6 or off > room + 0.6 and not w[3]) and _begins(w[2], frames, words):
				out.append("%s: «%s» %s px in, not %d" % [_name(p), str(w[0]).left(40).replace("\n", " "), snappedf(off, 0.1), room])
	return out


## Adds to `out` what is wrong at the top and at the bottom of raised panel `p`: bare words closer to its pad there than at their left.
func _look_ends(p: PanelContainer, out: Array[String]) -> void:
	var look := p.get_theme_stylebox("panel")
	if look.get_margin(SIDE_LEFT) < UiStyle.TIGHT.x or look.get_margin(SIDE_LEFT) == UiStyle.WELL_PAD:
		return
	var parts := []
	_rows(p, p, parts)
	# A panel that is given its height, stands larger than it asks for, or has a list or words that measure themselves in it may be taller than its lines.
	var column := p.get_child(0) as Control if p.get_child_count() > 0 else null
	if p.custom_minimum_size.y <= 0.0 and p.size.y < p.get_combined_minimum_size().y + 0.6 \
			and (column == null or column.custom_minimum_size.y <= 0.0) and not parts.any(func(r: Array) -> bool: return r.size() > 3):
		var under: float = p.size.y - look.get_margin(SIDE_BOTTOM) - parts.reduce(func(low: float, r: Array) -> float: return maxf(low, r[0].end.y), 0.0)
		var words: bool = not parts.is_empty() and parts.all(func(r: Array) -> bool: return r[1] != "" or r[0].end.y < p.size.y - look.get_margin(SIDE_BOTTOM) - under - 0.6)
		var line := "%s: %s px under its last line, %s at most" % [_name(p), snappedf(under, 0.1), MOST_UNDER if words else 0.0]
		if not parts.is_empty() and under > (MOST_UNDER if words else 0.0) + 0.6 and not _seen.has(line):
			_seen[line] = true
			out.append(line)
	for bottom: bool in [false, true]:
		var first := INF
		var at: Array = []
		for r: Array in parts:
			var off: float = p.size.y - look.get_margin(SIDE_BOTTOM) - r[0].end.y if bottom else r[0].position.y - look.get_margin(SIDE_TOP)
			if off < first:
				first = off
				at = r
		if at.is_empty() or at[1] in ["", PICTURE]:
			continue
		# (As much as beside the words that begin a line: a toast, a tip or a tag has none there, its pad is room enough.)
		var room := INF
		for r: Array in parts:
			if r[1] != "":
				room = minf(room, r[2] - look.get_margin(SIDE_LEFT))
		if room < FAR and first < minf(room, UiStyle.BAR_GAP) - 0.6:
			var line := "%s: «%s» %s px from the %s, not %d" % [_name(p), at[1].left(40).replace("\n", " "), snappedf(first, 0.1), "bottom" if bottom else "top", minf(room, UiStyle.BAR_GAP)]
			if not _seen.has(line):
				_seen[line] = true
				out.append(line)


## Gathers what `node` shows in the pixels of `p`: [rect, its words ("" for what is framed), where they begin, and of what
## is in a list true]; `off`: how far the list it is in would move up, scrolled to its end.
func _rows(node: Node, p: Control, out: Array, off := 0.0) -> void:
	for c: Node in node.get_children():
		if not c is Control or not c.visible:
			continue
		var r: Rect2 = p.get_global_transform().affine_inverse() * c.get_global_rect()
		r.position.y -= off
		if c is Label:
			if c.text != "":
				out.append([r, c.text, r.position.x + c.get_theme_stylebox("normal").get_margin(SIDE_LEFT)])
		elif c is TextureRect:
			if c.texture != null:
				out.append([r, PICTURE, r.position.x])
		elif c is RichTextLabel:
			# It measures itself a frame after its words change (the statistics), so its panel's height is not judged.
			out.append([r, "", r.position.x, true])
		elif (c is BoxContainer or c is GridContainer or c is MarginContainer) and c.custom_minimum_size.y > 0.0 and c.get_child_count() == 0:
			out.append([r, "", r.position.x])
		elif c is BoxContainer or c is GridContainer or c is MarginContainer:
			_rows(c, p, out, off)
		elif c is ScrollContainer and c.get_child_count() > 0 and c.get_child(0) is BoxContainer or c is ScrollContainer and c.get_child(0) is MarginContainer:
			var held := []
			_rows(c, p, held, off + maxf(0.0, c.get_child(0).size.y - c.size.y) - c.scroll_vertical)
			# Its top is the list's own, which lies under what stands over it.
			out.append([Rect2(r.position, Vector2(r.size.x, 0.0)), "", r.position.x, true])
			out.append_array(held.map(func(h: Array) -> Array: return [Rect2(h[0].position.x, maxf(h[0].position.y, r.position.y), h[0].size.x, maxf(h[0].end.y - maxf(h[0].position.y, r.position.y), 0.0)), h[1], h[2], true] if h[1] != "" else [h[0], "", h[0].position.x, true]))
		elif r.has_area() and (c.mouse_filter != Control.MOUSE_FILTER_IGNORE or c.draw.has_connections()):
			out.append([r, ""])


## Gathers the bare words ([text, where they begin, their rect, whether it is a picture: one may stand in the middle of its room], in the pixels of `p`) and the framed parts under `node`.
func _gather(node: Node, p: Control, words: Array, frames: Array) -> void:
	for c: Node in node.get_children():
		if c is CanvasItem and not c.visible or c is Window:
			continue
		if c is Control:
			var r: Rect2 = p.get_global_transform().affine_inverse() * c.get_global_rect()
			if c is Label and c.text != "" and c.horizontal_alignment in [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_FILL]:
				words.append([c.text, r.position.x + c.get_theme_stylebox("normal").get_margin(SIDE_LEFT), r, false])
			elif c is Switch and c.text != "":
				words.append([c.text, r.position.x + c.get_theme_stylebox("normal").get_margin(SIDE_LEFT), r, false])
				continue
			elif c is TextureRect:
				if c.texture != null and r.has_area():
					var side := maxf(0.0, (c.size.x - c.texture.get_width()) * 0.5) if c.stretch_mode == TextureRect.STRETCH_KEEP_CENTERED else 0.0
					words.append(["(picture %s)" % c.texture.resource_path.get_file(), r.position.x + side, r, true])
				continue
			elif c is BaseButton or c is LineEdit or c is TextEdit or c is PanelContainer and _framed(c) \
					or c.get_child_count() == 0 and not c is Label and not c is Container and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				# (A thin line is no frame.)
				if r.size.x > 0.0 and r.size.y >= 10.0:
					frames.append(r)
				continue
		_gather(c, p, words, frames)


static func _framed(p: PanelContainer) -> bool:
	return not p.get_theme_stylebox("panel") is StyleBoxEmpty


## Whether nothing stands left of rect `r` on its line.
static func _begins(r: Rect2, frames: Array, words: Array) -> bool:
	var left := func(o: Rect2) -> bool:
		return o.position.x < r.position.x - 1.0 and o.position.y < r.end.y - 2.0 and o.end.y > r.position.y + 2.0
	return not frames.any(left) and not words.any(func(w: Array) -> bool: return left.call(w[2]))


static func _name(p: Node) -> String:
	var n := p
	while n != null and n.get_script() == null:
		n = n.get_parent()
	return "?" if n == null else (n.get_script() as Script).resource_path.trim_prefix("res://src/client/ui/")
