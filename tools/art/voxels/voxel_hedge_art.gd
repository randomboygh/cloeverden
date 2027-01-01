extends RefCounted
## Voxel models of a piece of living hedge ("Plants", the "Living hedge" bundle) as it is held, lies and is shown before it is
## planted: a small bush clipped square in its clod of soil. Planted, a hedge is drawn by HedgeView. Called by `VoxelArt.prop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const SOIL := [Color(0.36, 0.25, 0.17), Color(0.43, 0.3, 0.2)]
const LEAVES := {
	"shrub_hedge": [Color(0.55, 0.68, 0.36), Color(0.36, 0.52, 0.29), Color(0.22, 0.37, 0.27)],
	"juniper_hedge": [Color(0.42, 0.62, 0.52), Color(0.27, 0.46, 0.41), Color(0.17, 0.32, 0.31)],
	"rosehip_hedge": [Color(0.6, 0.72, 0.34), Color(0.4, 0.56, 0.27), Color(0.25, 0.4, 0.24)],
}
const ROSE := Color(0.95, 0.62, 0.7)


## The piece of hedge `name`, null for a name not drawn here.
static func piece(name: String) -> VoxelModel:
	if not LEAVES.has(name):
		return null
	var m := VoxelModel.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for x in range(2, 6):
		for z in range(2, 6):
			m.set_voxel(Vector3i(x, 0, z), SOIL[rng.randi() % 2])
	for y in range(1, 8):
		for x in range(1, 7):
			for z in range(1, 7):
				var rim := int(x in [1, 6]) + int(z in [1, 6]) + int(y in [1, 7])
				if rim >= 2 and (rim == 3 or rng.randf() < 0.25):
					continue
				var tone := clampi(2 - int(y >= 6) - int(y >= 3) + (rng.randi() % 3 - 1), 0, 2)
				var rose := name == "rosehip_hedge" and rim > 0 and rng.randf() < 0.07
				m.set_voxel(Vector3i(x, y, z), ROSE if rose else LEAVES[name][tone])
	return m
