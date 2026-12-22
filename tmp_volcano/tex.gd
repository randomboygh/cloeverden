extends SceneTree
const TextureArt := preload("res://tools/art/texture_art.gd")
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var names := args.slice(1)
	var s := 5
	var img := Image.create_empty(3 * 32 * s + 40, names.size() * (32 * s + 10), false, Image.FORMAT_RGBA8)
	img.fill(Color("#2e2622"))
	for i in names.size():
		var pic := TextureArt.picture(names[i])
		for k in 3:
			var t := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
			for a in 2:
				for b in 2:
					t.blit_rect(pic, Rect2i(k * 16, 0, 16, 16), Vector2i(a * 16, b * 16))
			t.resize(32 * s, 32 * s, Image.INTERPOLATE_NEAREST)
			img.blit_rect(t, Rect2i(0, 0, 32 * s, 32 * s), Vector2i(k * (32 * s + 10), i * (32 * s + 10)))
	img.save_png(args[0])
	quit()
