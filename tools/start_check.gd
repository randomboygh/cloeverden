extends SceneTree
## Measures the starts of new worlds: over many seeds, kinds of world and biomes a start may be chosen in, how often a
## place fit for one is found, how far from the world's middle it lies, how far on foot water, clay, woods and food are
## from it, and how long the search takes. The search and the measures are the game's own (WorldGen.seek_spawn,
## StartFinder, StartLook):
## godot --headless --path . --script res://tools/start_check.gd -- [--seeds 4] [--from 50000] [--kinds 0,2]
##   [--biomes taiga,desert] [--rows]
## `--kinds`: numbers in WorldSetup.KINDS, all by default; `--biomes`: ids, the mod left out or not; `--rows` prints
## every start as well (tab separated). The worlds are measured side by side in worker threads: a world is about 10 s of a
## core with all the biomes, so 20 worlds take about a minute on four cores.
## The table has a row a biome, «meadow» being the start without a choice: in how many worlds a place was found, then in
## metres the middle one and the farthest of its ways, the trees near it (the middle one and the fewest) and the
## milliseconds of the search (the middle one and the longest).

const Biomes := preload("res://src/shared/content/biomes.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")
const Settings := preload("res://src/client/ui/settings/settings_base.gd")
const StartFinder := preload("res://src/shared/world/start_finder.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldSetup := preload("res://src/client/ui/menu/world_setup.gd")

## The seeds go so far apart.
const SEED_STEP := 7919
const HEAD := ["biome", "found", "from the middle", "water", "clay", "woods", "food", "trees", "ms"]

## The worlds: [kind, seed, generator] each.
var _worlds: Array[Array] = []
## The biomes measured, indices of Biomes; -1 the start without a choice.
var _biomes: Array[int] = [-1]
## Every start: {biome, kind, seed, found, at, ms, look}.
var _starts: Array[Dictionary] = []
var _lock := Mutex.new()
## The search for the start without a choice keeps what it found for the whole game (WorldGen._found_spawns): one at a time.
var _usual := Mutex.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(_arg(args, "--seeds", "4"))
	var from := int(_arg(args, "--from", "50000"))
	var kinds := Array(_arg(args, "--kinds", ",".join(range(WorldSetup.KINDS.size()).map(str))).split(","))
	var names := Array(_arg(args, "--biomes", "").split(",", false))
	for b in Biomes.RECORDS.size():
		var id: String = Biomes.RECORDS[b].id
		if Biomes.RECORDS[b].start != "" and Biomes.start_number(b) != 0 and (names.is_empty() or id in names or id.get_slice(":", 1) in names):
			_biomes.append(b)
	for kind: String in kinds:
		for i in seeds:
			_worlds.append([int(kind), from + i * SEED_STEP, WorldGen.new(from + i * SEED_STEP, 48, options_of(int(kind)), false)])
	var t0 := Time.get_ticks_msec()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_measure, _worlds.size(), -1, true))
	if args.has("--rows"):
		_print_rows()
	_print_table()
	print("%d worlds of %d kinds in %.0f s" % [_worlds.size(), kinds.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


static func _arg(args: PackedStringArray, name: String, otherwise: String) -> String:
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else otherwise


## The settings of a new world of kind `kind` of «New world», as the game would make it.
static func options_of(kind: int) -> Dictionary:
	var out := {}
	for k: String in LandLayout.SETTING_KEYS:
		out[k] = int(Settings.DEFAULTS["world_" + k])
	for i in WorldSetup.OPTIONS.size():
		out[WorldSetup.OPTIONS[i]] = WorldSetup.KINDS[kind][1][i]
	return out


## Finds the starts of world `i` in every biome measured (in a worker thread: it reads the content's tables only).
func _measure(i: int) -> void:
	var gen: WorldGen = _worlds[i][2]
	for b in _biomes:
		var out := {"biome": b, "kind": _worlds[i][0], "seed": _worlds[i][1]}
		var t0 := Time.get_ticks_usec()
		if b < 0:
			_usual.lock()
			t0 = Time.get_ticks_usec()
			gen.seek_spawn(-1)
			out.ms = (Time.get_ticks_usec() - t0) / 1000.0
			gen.look_round(-1)
			_usual.unlock()
			out.merge({"found": true, "at": gen.spawn_guess, "look": gen.start_look})
		else:
			var f := StartFinder.new(b)
			f.step(gen, -1)
			out.merge({"found": f.found, "at": f.at, "look": f.look, "ms": (Time.get_ticks_usec() - t0) / 1000.0})
		_lock.lock()
		_starts.append(out)
		_lock.unlock()


func _title(b: int) -> String:
	return "meadow" if b < 0 else str(Biomes.RECORDS[b].id).get_slice(":", 1)


func _print_rows() -> void:
	print("\t".join(["biome", "kind", "seed", "found", "x", "z", "water", "clay", "woods", "food", "trees", "plants", "ms"]))
	_starts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.biome, a.kind, a.seed] < [b.biome, b.kind, b.seed])
	for s in _starts:
		var row := [_title(s.biome), s.kind, s.seed, int(s.found), s.at.x, s.at.z]
		if s.found:
			row += [s.look.water, s.look.clay, s.look.woods, s.look.food, roundi(s.look.trees), roundi(s.look.plants)]
		else:
			row += ["", "", "", "", "", ""]
		print("\t".join(PackedStringArray((row + [roundi(s.ms)]).map(str))))


func _print_table() -> void:
	var table: Array[Array] = [HEAD]
	for b in _biomes:
		var all := _starts.filter(func(s: Dictionary) -> bool: return s.biome == b)
		var found := all.filter(func(s: Dictionary) -> bool: return s.found)
		var row := [_title(b), "%d of %d" % [found.size(), all.size()]]
		row.append(_ways(found.map(func(s: Dictionary) -> float: return Vector2(s.at.x, s.at.z).length())))
		for way: String in ["water", "clay", "woods", "food"]:
			row.append(_ways(found.map(func(s: Dictionary) -> float: return s.look.get(way))))
		var trees := found.map(func(s: Dictionary) -> float: return s.look.trees)
		trees.sort()
		row.append("%d (%d)" % [trees[trees.size() / 2], trees[0]] if not trees.is_empty() else "-")
		var times := all.map(func(s: Dictionary) -> float: return s.ms)
		times.sort()
		row.append("%d (%d)" % [times[times.size() / 2], times[-1]])
		table.append(row)
	for row in table:
		var line := ""
		for i in row.size():
			var wide := 0
			for other in table:
				wide = maxi(wide, str(other[i]).length())
			line += str(row[i]).rpad(wide + 2)
		print(line.strip_edges(false))


## The middle and the longest of ways `cells`, in metres.
static func _ways(cells: Array) -> String:
	if cells.is_empty():
		return "-"
	cells.sort()
	return "%s (%s)" % [_metres(cells[cells.size() / 2]), _metres(cells[-1])]


static func _metres(cells: float) -> String:
	return "far" if cells == INF else str(roundi(cells * WorldData.CELL))
