extends SceneTree
## Dumps buildings of the demo world (blocks with forms, things) as JSON beside it (demo_buildings.json), which
## make_blueprints.py takes the big ready blueprints from. Run: godot --headless --path . --script
## res://tools/art/blueprints/demo_export.gd (after the demo world changes).
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

# name: [x0, z0, x1, z1 (inclusive), base level or -1 (the building's floor)]
const BOXES := {
	"inn": [460, 1711, 474, 1725, -1],
	"timber": [372, 1663, 383, 1671, -1],
	"cottage": [356, 1664, 367, 1672, -1],
	"brick_hip": [385, 1663, 396, 1671, -1],
	"white": [418, 1650, 429, 1658, -1],
	"bakery": [405, 1700, 419, 1708, -1],
	"barn": [328, 1700, 342, 1711, -1],
	"shop": [478, 1739, 492, 1746, -1],
	"smithy": [372, 1700, 386, 1708, -1],
	"church": [410, 1671, 433, 1682, -1],
	"bell_tower": [402, 1662, 410, 1670, -1],
	"keep": [504, 1664, 518, 1678, -1],
	"hall": [479, 1662, 502, 1673, -1],
	"barracks": [478, 1676, 489, 1696, -1],
	"stall": [477, 1718, 483, 1723, -1],
	"gate": [486, 1743, 510, 1753, -2],
}

func _init():
	load("res://src/shared/content/content.gd").test_mods = true
	var DemoWorld: GDScript = load("res://src/shared/world/demo_world.gd")
	var gen = DemoWorld.new(WorldStore.DEMO_SEED, 48, {})
	var plan: Dictionary = DemoWorld.plan()
	var built := {}
	for role: String in plan.blocks:
		if not role in ["gravel", "sand"]:
			built[DemoWorld.block(role)] = true
	var things: Array = gen.plan_things()
	var probe := Placed.new()
	var out := {}
	for name: String in BOXES:
		var b: Array = BOXES[name]
		gen.generate_area(Vector2i(int(b[0]) >> 4, int(b[1]) >> 4), Vector2i((int(b[2]) >> 4) + 1, (int(b[3]) >> 4) + 1))
		var w = gen.world
		var base: int = b[4]
		if base < 0:
			# The building's floor: the lowest built cell over the plot at its middle.
			var mx: int = (int(b[0]) + int(b[2])) / 2
			var mz: int = (int(b[1]) + int(b[3])) / 2
			base = gen.ground_at(mx, mz)
			if int(b[4]) == -2:
				base = 9999
				for x in range(b[0], b[2] + 1):
					for z in range(b[1], b[3] + 1):
						base = mini(base, gen.ground_at(x, z) + 1)
		var cells := []
		for x in range(b[0], b[2] + 1):
			for z in range(b[1], b[3] + 1):
				for y in range(base, base + 40):
					var m: int = w.get_cell(x, y, z)
					if built.has(m):
						cells.append([x - b[0], y - base, z - b[1], Mat.IDS[m], w.forms.get(Vector3i(x, y, z), 0)])
		var ts := []
		for t: Array in things:
			var c: Vector3i = t[1]
			# A door or a window may fill a wall of the box from a north-west cell outside it.
			var filled: Array = probe.volume_of(t[0], c, t[2]) if Placed.is_opening(t[0]) else [c]
			if c.y >= base and filled.any(func(f: Vector3i) -> bool: return f.x >= b[0] and f.x <= b[2] and f.z >= b[1] and f.z <= b[3]):
				ts.append([t[0], c.x - b[0], c.y - base, c.z - b[1], t[2], t[4]])
		out[name] = {"cells": cells, "things": ts, "base": base}
		print(name, " cells ", cells.size(), " things ", ts.size(), " base ", base)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://tools/art/blueprints/demo_buildings.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out) + "\n")
	f.close()
	quit()
