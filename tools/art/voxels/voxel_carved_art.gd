extends RefCounted
## The models of the "Carved wood" bundle ("Tools"): doors and shutters carved in three patterns, drawn as letters inside a
## frame a voxel wide: `.` the wood, `l` the carving, `h` its brightest parts, `s` a groove.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## A leaf 8 voxels by 16 without its frame's sides, from the top row down; the frame takes the first and the last. The
## leaves of a double door are `sun2` and its mirror: half a sun each.
const DOOR := {
	"sun": [
		"......", "......", "..ll..", "......", "l.ll.l", ".l..l.", "..hh..", ".hhhh.",
		"llhhll", "ssssss", "..ll..", ".l..l.", "l.hh.l", ".l..l.", "..ll..", "......",
	],
	"sun2": [
		"......", "......", ".....l", "l....l", ".l...l", "..l..l", "....hh", "...hhh",
		"lllhhh", "ssssss", "..ll..", ".l..l.", "l.hh.l", ".l..l.", "..ll..", "......",
	],
	"vine": [
		"......", ".ll...", "lhl...", "...s..", "..s.ll", "..slhl", "..s...", "ll.s..",
		"lhls..", "...s..", "..s.ll", "..slhl", "..s...", "ll.s..", "lhls..", "..ss..",
	],
	"rhomb": [
		"ssssss", "..ll..", ".l..l.", "l.ss.l", ".l..l.", "..ll..", ".l..l.", "l.ss.l",
		".l..l.", "..ll..", ".l..l.", "l.ss.l", ".l..l.", "..ll..", "ssssss", "......",
	],
}
## The leaves of shutters 8 by 16.
const SHUTTER := {
	"sun": [
		"......", ".....l", "l....l", ".l...l", "..l..l", "....hh", "...hhh", "lllhhh",
		"ssssss", "..ll..", ".l..l.", "l.hh.l", ".l..l.", "..ll..", "......", "......",
	],
	"vine": [
		"......", "...ll.", "..lhl.", "..s...", ".s....", ".s.ll.", ".slhl.", "..s...",
		"ll.s..", "lhls..", "...s..", "..s.ll", "..slhl", "..s...", "..s...", "......",
	],
	"rhomb": [
		"......", "..ll..", ".l..l.", "l.ss.l", "l.ss.l", ".l..l.", "..ll..", "ssssss",
		"ssssss", "..ll..", ".l..l.", "l.ss.l", "l.ss.l", ".l..l.", "..ll..", "......",
	],
}
## Those of the smaller windows, inside their frame: 8 by 8, 4 by 16 and 4 by 8.
const SHUTTER_8X8 := {
	"sun": [".l...l", "..l..l", "....hh", "...hhh", "..lhhh", "ssssss"],
	"vine": ["...ll.", "..lhl.", "..s...", ".s.ll.", ".slhl.", "..s..."],
	"rhomb": ["..ll..", ".l..l.", "l.ss.l", "l.ss.l", ".l..l.", "..ll.."],
}
const SHUTTER_4X16 := {
	"sun": ["..", ".l", "l.", ".l", "lh", "hh", "ss", "..", "ll", "hh", "hh", "ll", "..", ".."],
	"vine": [".l", "lh", "s.", "s.", "l.", "hs", ".s", ".l", "sh", "s.", "l.", "hs", ".s", ".s"],
	"rhomb": ["..", "ll", "..", "ss", "..", "ll", "..", "..", "ll", "..", "ss", "..", "ll", ".."],
}
const SHUTTER_4X8 := {
	"sun": [".l", "l.", ".l", "lh", "hh", "ss"],
	"vine": [".l", "lh", "s.", "sl", ".h", ".s"],
	"rhomb": ["..", "ll", "ss", "ss", "ll", ".."],
}
const TONES := {".": Color8(128, 79, 46), "d": Color8(89, 54, 31), "l": Color8(204, 153, 94), "s": Color8(69, 41, 23), "h": Color8(237, 194, 128)}
const BRASS := Color8(191, 140, 64)


static func prop(kind: String) -> VoxelModel:
	var m := VoxelModel.new()
	var name := kind.trim_prefix("carved_door_")
	if not name.ends_with("_2x2"):
		_leaf(m, DOOR[name], Vector2i(8, 16), 0, false)
		_knob(m, 6)
		return m
	name = name.trim_suffix("_2x2")
	var grid: Array = DOOR.get(name + "2", DOOR[name])
	_leaf(m, grid, Vector2i(8, 16), 0, false)
	_leaf(m, grid, Vector2i(8, 16), 8, true)
	_knob(m, 6)
	_knob(m, 9)
	return m


## A leaf of shutters `name` (`carved_shutters_<pattern>_<width>x<height>`): the west one shut, along the north edge.
static func leaf(name: String) -> VoxelModel:
	var at := name.trim_prefix("carved_shutters_").split("_")
	var size := Vector2i(at[1].get_slice("x", 0).to_int(), at[1].get_slice("x", 1).to_int())
	var grids: Dictionary = {Vector2i(8, 16): SHUTTER, Vector2i(8, 8): SHUTTER_8X8, Vector2i(4, 16): SHUTTER_4X16, Vector2i(4, 8): SHUTTER_4X8}[size]
	var m := VoxelModel.new()
	_leaf(m, grids[at[0]], size, 0, false)
	return m


## A pair of shutters `name` lying on the ground, one leaf half over the other.
static func drop(name: String) -> VoxelModel:
	var m := VoxelModel.new()
	var one := leaf(name + "_8x8")
	for i in 2:
		for p: Vector3i in one.voxels:
			if p.z == 0:
				m.set_voxel(Vector3i(p.x - 6 + i * 4, i, 1 - p.y + i * 2), one.voxels[p])
	return m


## Lays leaf `grid` of `size` from `x`, two voxels thick, mirrored or not. A grid as tall as the leaf has rows for its frame's
## top and bottom too, which are not looked at.
static func _leaf(m: VoxelModel, grid: Array, size: Vector2i, x: int, mirrored: bool) -> void:
	var skip := 0 if grid.size() == size.y else 1
	for y in size.y:
		for k in size.x:
			var c := "d"
			if k > 0 and k < size.x - 1 and y > 0 and y < size.y - 1:
				c = grid[size.y - 1 - y - skip][k - 1]
			for z in 2:
				m.set_voxel(Vector3i(x + (size.x - 1 - k if mirrored else k), y, z), TONES[c])


static func _knob(m: VoxelModel, x: int) -> void:
	m.set_voxel(Vector3i(x, 7, 2), BRASS)
	m.set_voxel(Vector3i(x, 6, 2), BRASS.darkened(0.35))
