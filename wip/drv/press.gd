extends "res://tools/shot.gd"
## Throwaway: windows with every button at least PRESS UI pixels tall (square ones as wide), at several sizes in one run.

const BuildBar := preload("res://src/client/ui/build_bar.gd")
const UP := Vector2i(1200, 2608)
const SIDE := Vector2i(2608, 1200)
var ways := ["p"]
var sizes := [40]
var tag := ""
## The windows the sizes are of: not the HUD's own parts.
const WINDOWS := ["inventory_window", "settings_menu", "knowledge_book", "map_view", "trade_window", "book_window", "paint_window",
	"music_window", "sign_window", "mirror_window", "note_window", "own_note_window", "bookshelf_window", "host_screen", "join_screen",
	"world_list", "world_setup", "ui_gallery", "content_editor", "person_card", "ask_list", "main_menu", "consent_window", "hud_menus", "death_screen"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ways="):
			ways = Array(a.trim_prefix("--ways=").split(","))
		elif a.begins_with("--sizes="):
			sizes = Array(a.trim_prefix("--sizes=").split(",")).map(func(x: String) -> int: return int(x))
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
	super._initialize()
	names = names.filter(func(n: String) -> bool: return not n.begins_with("--"))


func _top_windows() -> Array:
	var out := []
	for c in main.hud.get_children():
		if not (c is Control) or not c.visible:
			continue
		var s: Script = c.get_script()
		var n := s.resource_path.get_file().get_basename() if s != null else ""
		if n in WINDOWS or c == main.hud.menu_panel:
			out.append(c)
	if main.get("menu") != null and main.menu != null:
		out.append(main.menu)
	return out


## Every button under `n` at least `t` tall (and as wide, for one of a picture alone).
func _grow(n: Node, t: int) -> int:
	var k := 0
	for c in n.get_children(true):
		k += _grow(c, t)
		if c is BaseButton or c is LineEdit:
			var was: Vector2 = c.get_meta("was", c.custom_minimum_size)
			c.set_meta("was", was)
			var to := was
			var least: Vector2 = c.get_minimum_size()
			if maxf(was.y, least.y) < t:
				to.y = t
			if c is Button and c.text == "" and maxf(was.x, least.x) < t and not c.has_meta("narrow") and _own_width(c):
				to.x = t
			if c.custom_minimum_size != to:
				c.custom_minimum_size = to
				k += 1
	return k


## Pictures twice as large in the buttons under `n` with room for them.
func _icons(n: Node) -> void:
	for c in n.get_children(true):
		_icons(c)
		if c is Button and c.icon != null and minf(c.size.x, c.size.y) >= 38 and c.icon.get_width() <= 18 and (c.text == "" or c == main.hud.bag._use):
			c.icon = BuildBar.twice(c.icon)


## Whether button `b` may be widened: not a kinds tab of the bag (its column would push the cells).
func _own_width(b: Control) -> bool:
	var p := b.get_parent()
	while p != null:
		if p.get_script() != null and (p.get_script() as Script).resource_path.get_file() in ["icon_tabs.gd", "switch.gd"]:
			return false
		p = p.get_parent()
	return true


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	Lang.use("ru")
	for way: String in ways:
		var to := UP if way == "p" else SIDE
		if root.size != to:
			root.size = to
			for i in 8:
				await process_frame
		for t: int in sizes:
			Engine.set_meta("ui_press", {30: 0, 40: 1, 48: 2}.get(t, 1))
			Engine.set_meta("ui_tab", t if t > 30 else 0)
			Engine.set_meta("ui_rest", 4 * (t - 30) if way == "p" else t - 30)
			for w: Control in _top_windows():
				for round in 3:
					_grow(w, t)
					if w.has_method("refresh") and w.get_method_argument_count("refresh") == 0:
						w.refresh()
					if w.has_method("fit") and w.get_method_argument_count("fit") >= 1:
						w.fit(main.hud.size)
					elif w.has_method("show_fitted"):
						w.show_fitted()
					await process_frame
					await process_frame
			for i in 8:
				main.view.wake()
				if i == 5 and t >= 40:
					for w: Control in _top_windows():
						_icons(w)
				await process_frame
			root.get_texture().get_image().save_png(out_dir.path_join("%s-%s-%d%s.png" % [shot_name, way, t, tag]))
	if root.size != UP:
		root.size = UP
	keys_only = true
	await super._take_pictures(shot_name, shot)
	keys_only = false


func _clear_after(shot: Dictionary) -> void:
	super._clear_after(shot)
	main.hud.close_windows()
	Lang.use("ru")
	for i in 4:
		await process_frame
