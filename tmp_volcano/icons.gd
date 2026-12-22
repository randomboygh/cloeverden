extends SceneTree
## Throwaway: a sheet of icons as tools/art draws them.
const IconArt := preload("res://tools/art/icon_art.gd")
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var names := args.slice(1)
	var s := 12
	var cols := 8
	var rows := ceili(float(names.size()) / cols)
	var img := Image.create_empty(cols * (12 * s + 16), rows * (12 * s + 16), false, Image.FORMAT_RGBA8)
	img.fill(Color("#2e2622"))
	for i in names.size():
		var pic := IconArt.picture(names[i])
		if pic == null:
			print("no ", names[i])
			continue
		pic.convert(Image.FORMAT_RGBA8)
		pic.resize(pic.get_width() * s, pic.get_height() * s, Image.INTERPOLATE_NEAREST)
		img.blend_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i((i % cols) * (12 * s + 16) + 8, (i / cols) * (12 * s + 16) + 8))
	img.save_png(out)
	quit()
