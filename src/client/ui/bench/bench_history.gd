extends RefCounted
## What the benchmark keeps on the device from one start of the game to the next (Benchmark; the user's ask 2026-12-29): the
## frames a second of the last quick checks, which «Бенчмарк» sets side by side (BenchPage), and the lines of the last report.

const PATH := "user://bench_history.json"
## The quick checks kept, the newest last.
const MOST := 10
## The scenes of the quick check (BenchPlans' base, BenchQuick.cases `scene`) and how the page calls them.
const SCENES := [["the forest by day", "[bench_forest]"], ["the walk through new land", "[bench_walk]"],
	["the camp by day", "[bench_camp]"], ["the camp in a storm", "[bench_storm]"], ["the camp in a blizzard", "[bench_blizzard]"],
	["the camp at night with a torch", "[bench_night]"], ["the camp at night in a storm", "[bench_night_storm]"]]
## A change of the frames a second this large (a share) is told as one: less is what two checks of one version differ by.
const TELLS := 0.07


## What is kept: {checks: [{at (unix, s), version, hz, fps: {scene: frames a second}}], lines: [Benchmark.lines], at (unix)}.
static func kept(path := PATH) -> Dictionary:
	var out := {"checks": [], "lines": [], "at": 0}
	if not FileAccess.file_exists(path):
		return out
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return out
	for k: String in out:
		if typeof(json.data.get(k)) == typeof(out[k]) or out[k] is int and json.data.get(k) is float:
			out[k] = json.data[k]
	out.checks = out.checks.filter(func(c: Variant) -> bool: return c is Dictionary and c.get("fps") is Dictionary)
	out.lines = out.lines.filter(func(l: Variant) -> bool: return l is Array and l.size() == 3)
	return out


## Keeps the report `lines` of a run ended now and, of a quick check, `check` (check_of; {} of another run).
static func keep(lines: Array, check: Dictionary, path := PATH) -> void:
	var all := kept(path)
	all.lines = lines
	all.at = int(Time.get_unix_time_from_system())
	if not check.is_empty():
		all.checks = (all.checks + [check]).slice(-MOST)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all))


## A quick check's row by its cases `results`: the version `version`, the screen's rate `rate` (0 not known).
static func check_of(results: Array, version: String, rate: float) -> Dictionary:
	var fps := {}
	for r: Dictionary in results:
		if r.scene != "":
			fps[r.scene] = roundi(r.all_fps)
	return {"at": int(Time.get_unix_time_from_system()), "version": version, "hz": roundi(rate), "fps": fps}


## How scene `scene` of `check` stands against that of `before`: 1 faster, -1 slower, 0 alike or not to be told, as the screens
## ran at other rates.
static func change(check: Dictionary, before: Dictionary, scene: String) -> int:
	var a := float(check.fps.get(scene, 0))
	var b := float(before.get("fps", {}).get(scene, 0))
	if a <= 0.0 or b <= 0.0 or int(check.get("hz", 0)) != int(before.get("hz", 0)) or absf(a - b) < maxf(1.0, b * TELLS):
		return 0
	return 1 if a > b else -1
