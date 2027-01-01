extends RefCounted
## Whether what stands in a button keeps inside it: a picture larger than its cell lies over the next ones
## (docs/systems/ui/kit.md «Cells»). Asked by the scene tests at every window they open (save_test, `_frames`) and of
## the lists of works by editor_test.

## A part may reach so far past its button (UI px: a rounding).
const SLACK := 1.0

## A card's picture has room round the card for its edges raised to the light (CardFace.CANVAS): it lies over the button by that much.
const CARDS := ["book/album_grid.gd", "book/album_card.gd", "book/thing_page.gd"]

## The parts told of already.
var _seen := {}


## What reaches past the button it stands in under `root`, and was not told yet: a line each.
func wrong(root: Node) -> Array[String]:
	var out: Array[String] = []
	for b: BaseButton in root.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.clip_contents and b.size.x > 0.0:
			_look(b, b, out)
	return out


func _look(node: Node, b: BaseButton, out: Array[String]) -> void:
	for c: Node in node.get_children():
		if not c is Control or not c.visible or c.top_level or c is BaseButton:
			continue
		var r := _shown(c)
		if r.has_area():
			r = b.get_global_transform().affine_inverse() * (c.get_global_transform() * r)
			if not (c is TextureRect and _name(b) in CARDS) and not Rect2(Vector2.ZERO, b.size).grow(SLACK).encloses(r):
				var line := "%s in %s «%s»: %s, the button is %s" % [c.get_class(), _name(b), b.text if b is Button else "", r, b.size]
				if not _seen.has(line):
					_seen[line] = true
					out.append(line)
		if not c.clip_contents:
			_look(c, b, out)


## What `c` itself draws, in its own pixels: a picture kept in its size may be larger than the room it has.
static func _shown(c: Control) -> Rect2:
	if c is TextureRect:
		if c.texture == null:
			return Rect2()
		if c.stretch_mode == TextureRect.STRETCH_KEEP_CENTERED and not c.clip_contents:
			var s: Vector2 = c.texture.get_size()
			return Rect2((c.size - s) * 0.5, s)
	elif c is Label and c.text == "" or c is Container:
		return Rect2()
	return Rect2(Vector2.ZERO, c.size)


static func _name(p: Node) -> String:
	var n := p
	while n != null and n.get_script() == null:
		n = n.get_parent()
	return "?" if n == null else (n.get_script() as Script).resource_path.trim_prefix("res://src/client/ui/")
