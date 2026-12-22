extends "res://tools/shot.gd"
## Throwaway: every shot named, held upright and on the side at a phone's 1200x2608, with the sizes of what can be pressed.

const UP := Vector2i(1200, 2608)
const SIDE := Vector2i(2608, 1200)
var ways := ["p", "l"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ways="):
			ways = Array(a.trim_prefix("--ways=").split(","))
	super._initialize()
	names = names.filter(func(n: String) -> bool: return not n.begins_with("--"))


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	Lang.use("ru")
	for way: String in ways:
		var to := UP if way == "p" else SIDE
		if root.size != to:
			root.size = to
		if str(shot.get("team", "")) == "person":
			for i in 8:
				await process_frame
			var at: Vector2 = main.view.camera.unproject_position(main.others.people[3].figure.global_position)
			main.hud.person.show_person(3, "Вова", at * main.view.view_scale + main.view.container.global_position)
		for i in 14:
			main.view.wake()
			await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(out_dir.path_join("%s-%s.png" % [shot_name, way]))
		var f := FileAccess.open(out_dir.path_join("%s-%s.json" % [shot_name, way]), FileAccess.WRITE)
		f.store_string(JSON.stringify(_presses()))
		f.close()
	if root.size != UP:
		root.size = UP
		for i in 6:
			await process_frame
	keys_only = true
	await super._take_pictures(shot_name, shot)
	keys_only = false


func _clear_after(shot: Dictionary) -> void:
	super._clear_after(shot)
	main.hud.close_windows()
	for c in main.hud.get_children():
		var s: Script = c.get_script()
		if s != null and c.has_method("close") and (s.resource_path.contains("window") or s.resource_path.contains("book")) and c.visible and c != main.hud.bag:
			c.close()
	Lang.use("ru")
	for i in 4:
		await process_frame


## What can be pressed on the screen now: [window, class, name, text, x, y, w, h] in screen pixels.
func _presses() -> Array:
	var out := []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not n.visible:
			continue
		if n is CanvasLayer and not n.visible:
			continue
		for c in n.get_children(true):
			stack.append(c)
		if not n is Control or n.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		var c: Control = n
		if not (c is BaseButton or c is LineEdit or c is Slider or c.has_signal("pressed") or c.has_signal("turned")):
			continue
		var r := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		var clipped := r
		var p := c.get_parent()
		while p != null:
			if p is Control and (p.clip_contents or p is ScrollContainer):
				clipped = clipped.intersection(p.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, p.size))
			p = p.get_parent()
		if clipped.size.x < 4 or clipped.size.y < 4:
			continue
		var up: Node = c
		while up.get_parent() != null and up.get_parent() != main.hud and up.get_parent() != root:
			up = up.get_parent()
		var win := ""
		if up.get_script() != null:
			win = (up.get_script() as Script).resource_path.get_file().get_basename()
		var words := ""
		if c is Button:
			words = Lang.t(c.text)
		var kind := c.get_class()
		if c.get_script() != null:
			kind += ":" + (c.get_script() as Script).resource_path.get_file().get_basename()
		out.append([win if win != "" else str(up.name), kind, words, Lang.t(c.tooltip_text), roundf(r.position.x), roundf(r.position.y), roundf(r.size.x), roundf(r.size.y), roundf(clipped.size.x), roundf(clipped.size.y), c is BaseButton and c.disabled])
	return out
