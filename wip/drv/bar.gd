extends "/tmp/drv/win.gd"
func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	if OS.get_environment("UI_MORE") != "":
		main.hud.build_bar._open_more(true)
	await super._take_pictures(shot_name, shot)
	if main.hud.build_bar.get("_more_list") != null:
		main.hud.build_bar._open_more(false)
