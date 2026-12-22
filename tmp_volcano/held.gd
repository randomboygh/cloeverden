extends SceneTree
## Writes the held sheets of the prototype things without drawing everything else.
const ToolArt := preload("res://tools/art/tool_art.gd")

func _init() -> void:
	for a: Array in [["obsidian_knife", "slash"], ["obsidian_sword", "slash"], ["sulfur_torch", "reach"]]:
		var path := "res://content/tools/obsidian/sprites/held/%s.png" % a[0]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var img := ToolArt.sheet(a[0], a[1])
		print(path, " ", img.get_size(), " ", img.save_png(path))
	quit()
