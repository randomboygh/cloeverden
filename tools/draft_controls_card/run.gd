extends "res://tools/shot.gd"
## Every look of the controls card over the real HUD, on each screen, in one run: the world is
## drawn once a screen, then held still while the looks change.
const Card := preload("res://tools/draft_controls_card/card.gd")

var screens := [["phone", Vector2i(1200, 2608), true], ["side", Vector2i(2608, 1200), true], ["pc", Vector2i(1920, 1080), false],
	["left", Vector2i(1200, 2608), true, {"left_handed": true}], ["leftside", Vector2i(2608, 1200), true, {"left_handed": true}],
	["big", Vector2i(1200, 2608), true, {"ui_size": 3}], ["bigside", Vector2i(2608, 1200), true, {"ui_size": 3}],
	["huge", Vector2i(1200, 2608), true, {"ui_size": 4}], ["float", Vector2i(1200, 2608), true, {"floating_stick": true}]]
var looks := ["list", "marks", "numbers"]


func _take_pictures(_n: String, _shot: Dictionary) -> void:
	var only := OS.get_environment("CARD")
	for s: Array in screens:
		if only != "" and not s[0] in only.split(","):
			continue
		root.size = s[1]
		main.view.turning = s[2]
		main.view.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		main.view.on_screen_resized()
		main.controls.set_touch(s[2])
		main.hud.set_touch(s[2])
		main.settings.set_value("show_help", false)
		var own: Dictionary = s[3] if s.size() > 3 else {}
		for k: String in own:
			main.settings.set_value(k, own[k])
		main.view.on_screen_resized()
		main.view.look_at_player()
		for i in 6:
			await process_frame
		for l: String in looks:
			if (l == "numbers" and not s[2]) or (l != "marks" and s.size() > 3):
				continue
			var card = Card.new(main.hud, l, s[2])
			card.open()
			for i in 3:
				await process_frame
			card.settle()
			for i in 3:
				await process_frame
			root.get_texture().get_image().save_png(out_dir.path_join("%s-%s.png" % [s[0], l]))
			card.close()
			await process_frame
		for k: String in own:
			main.settings.set_value(k, false if own[k] is bool else 2)
