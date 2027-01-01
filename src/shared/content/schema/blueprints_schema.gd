extends RefCounted
## A ready blueprint (Blueprints, decision 231): a building the build mode's «Blueprints» tab lays as a ghost
## at once, opened by the building skill's `level`, listed under its `kind`. Its cells are `layers` bottom up,
## each a list of rows north to south, each a string of letters west to east, all `size` [x, y, z] across; a
## letter is a `legend` entry "<part or item> [ramp|upper|stairs|hip|notch n|e|s|w] [down]" (a part names
## a block of `parts`; «down»: the block runs down to the ground under it as a foundation), ' ' leaves a cell
## as it is, '.' keeps it empty. `ground`: its lowest so many layers go into the ground (a cellar).
## `things` are built with it (doors, windows, ladders, a hearth, lights: a light `hang`s 0 standing, 1..4 on its
## wall north, east, south, west, 5 from the ceiling), `extras` are its furniture, laid only when asked; each at
## [x, y, z] of its north-west cell, turned `turn` quarters. A
## stretched one (a bridge, a wall, a street) repeats its layers' columns `stretch` [from, to] along
## `stretch_axis`, each repeat `rise` levels higher on the near side (stairs). `swap`: the blocks a part may
## be swapped for before it is laid. The title is a translation key. Items are named in full (`tools:door`) as
## plain strings, binding no bundle: a blueprint whose items are not all loaded is not offered (Blueprints.possible).
const FIELDS := {
	"kind": {"type": "enum", "values": ["home", "work", "water", "guard", "yard"]},
	"level": {"type": "int", "min": 0, "max": 10, "default": 0},
	"size": {"type": "list", "of": "int", "len": 3, "min": 1, "max": 48},
	"ground": {"type": "int", "min": 0, "max": 8, "default": 0},
	"parts": {"type": "map", "of": "string", "default": {}},
	"legend": {"type": "map", "of": "string", "default": {}},
	"layers": {"type": "layers", "default": []},
	"things": {"type": "entries", "default": [], "fields": {
		"item": {"type": "string"},
		"at": {"type": "list", "of": "int", "len": 3, "min": -48, "max": 48},
		"turn": {"type": "int", "min": 0, "max": 3, "default": 0},
		"hang": {"type": "int", "min": 0, "max": 5, "default": 0},
	}},
	"extras": {"type": "entries", "default": [], "fields": {
		"item": {"type": "string"},
		"at": {"type": "list", "of": "int", "len": 3, "min": -48, "max": 48},
		"turn": {"type": "int", "min": 0, "max": 3, "default": 0},
	}},
	"stretch": {"type": "list", "of": "int", "len": 2, "min": 0, "max": 47, "default": [0, -1]},
	"stretch_axis": {"type": "enum", "values": ["x", "z"], "default": "x"},
	"rise": {"type": "int", "min": 0, "max": 2, "default": 0},
	"swap": {"type": "map", "of": "list", "item_of": "string", "default": {}},
}
