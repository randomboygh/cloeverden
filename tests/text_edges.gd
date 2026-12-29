extends RefCounted
## Whether the words of every panel shown keep the kit's one left edge (docs/systems/ui/kit.md «The words' edge»): what has
## a frame of its own (a button, a field, a list's well) reaches the panel's pad, and bare words that begin a line (a
## text, a switch's caption, a picture) stand UiStyle.BAR_GAP further in, all of them alike; in a sunken well both stand
## on one edge. Asked by the scene tests at every
## window they open (save_test, `_sweep` and `_frames`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")

## Words so far from the pad are of a second column, or stand under others of their line.
const FAR := 20.0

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
