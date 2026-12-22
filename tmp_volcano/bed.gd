extends SceneTree
const VoxelArt := preload("res://tools/art/voxel_art.gd")
func _init() -> void:
	for a: Array in [["volcanic_ash_bed", true]]:
		print(VoxelArt.drop(a[0]).to_image(a[1]).save_png("res://content/resources/volcanic/models/%s.png" % a[0]))
	quit()
