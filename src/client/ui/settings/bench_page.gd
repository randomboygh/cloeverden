extends RefCounted
## «Бенчмарк» (the "bench" page of settings_menu.gd, opened from «Другое» with the player's consent; the user's ask
## 2026-12-29): the quick check with its button, what the last ones on this device came to side by side (BenchHistory), the
## detailed runs (BenchPlans.KINDS: a switch each, any together, with what they time and how long) and their button, which says
## how long those turned on take; the last report; how it goes, folded. While one runs, its case instead.

const History := preload("res://src/client/ui/bench/bench_history.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## The checks shown side by side, the newest last, and the width of the column of each, in UI pixels.
const SHOWN := 3
const COLUMN := 66

## The settings window this page is shown in.
var menu
## «Запустить» of the detailed runs, by which the tests start them.
var start: Button


func _init(settings_menu) -> void:
	menu = settings_menu


## Adds the page's rows to the menu's list (settings_menu._fill).
func fill() -> void:
	start = null
	var bench = menu.game.benchmark
	if not bench.changed.is_connected(_changed):
		bench.changed.connect(_changed)
	if bench.running:
		menu.list.add_child(menu._paragraph(Lang.f("[benchmark_progress]", [bench.step, bench.steps]) + "\n" + bench.case_name, UiStyle.INK))
		return
	var can: bool = bench.can_start()
	if not can:
		menu.list.add_child(menu._paragraph("[benchmark_not_here]", UiStyle.ACCENT))
	for c: Array in bench.SHORT:
		menu.list.add_child(Kit.section("clock", c[1], c[1]))
		menu.list.add_child(menu._paragraph(c[2], UiStyle.MUTED))
		var b: Button = menu._add_action(Lang.f("[benchmark_run_for]", [bench.estimate([c[0]])[1]]),
			func() -> void: bench.run([c[0]]), true)
		UiStyle.accent(b)
		_works(b, can)
	_add_checks(History.kept().checks)
	menu.list.add_child(Kit.section("chart", "[benchmark_long]", "[benchmark_long]"))
	menu.list.add_child(menu._paragraph("[benchmark_long_note]", UiStyle.MUTED))
	for i in bench.KINDS.size():
		var k: String = bench.KINDS[i]
		var est: Array = bench.estimate([k])
		menu._add_row(bench.KIND_NAMES[i], ["[off]", "[on]"], func() -> int: return int(bench.is_picked(k)),
			func(on: int) -> void:
				bench.pick(k, on == 1)
				_tell_start(),
			"", Callable(), Lang.t(bench.KIND_NOTES[i]) + "\n" + Lang.f("[benchmark_cases]", [est[0], est[1]]))
	start = menu._add_action("", func() -> void: bench.run(bench.picked), true)
	_tell_start()
	if not bench.lines.is_empty():
		menu.list.add_child(Kit.section("book", "[benchmark_report]", "[benchmark_report]"))
		Kit.leads(menu._add_action("[benchmark_open_report]", func() -> void: menu.show_benchmark()))
	var strip := FoldStrip.new("ask", "[benchmark_how]")
	menu.list.add_child(strip)
	var part := FoldPart.new(strip)
	menu.list.add_child(part)
	part.column.add_child(menu._paragraph("[benchmark_note]", UiStyle.MUTED))
	strip.turned.connect(func(on: bool) -> void: part.turn(on, menu, menu.scroll))
	part.put(false)


## The last checks `checks` side by side: a column each under its version and day, a line for each scene, its frames a second,
## the newest's green where they are more than the check's before it and red where they are fewer.
func _add_checks(checks: Array) -> void:
	if checks.is_empty():
		return
	menu.list.add_child(menu._paragraph("[benchmark_checks]", UiStyle.INK))
	var shown := checks.slice(-SHOWN)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.field())
	menu.list.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = shown.size() + 1
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 5)
	panel.add_child(grid)
	_cell(grid, "[bench_version]", UiStyle.MUTED)
	for c: Dictionary in shown:
		var day := Time.get_date_dict_from_unix_time(int(c.at) + int(Time.get_time_zone_from_system().bias) * 60)
		_cell(grid, "%s\n%02d.%02d" % [c.version, day.day, day.month], UiStyle.MUTED)
	for s: Array in History.SCENES:
		if not shown.any(func(c: Dictionary) -> bool: return c.fps.has(s[0])):
			continue
		_cell(grid, s[1], UiStyle.INK)
		for i in shown.size():
			var c: Dictionary = shown[i]
			var newest := i == shown.size() - 1
			var to: int = History.change(c, shown[i - 1], s[0]) if newest and i > 0 else 0
			_cell(grid, str(int(c.fps[s[0]])) if c.fps.has(s[0]) else "–",
				[UiStyle.DANGER, UiStyle.INK if newest else UiStyle.MUTED, UiStyle.GOOD][to + 1])
	if shown.any(func(c: Dictionary) -> bool: return int(c.get("hz", 0)) > 0):
		_cell(grid, "[bench_screen]", UiStyle.MUTED)
		for c: Dictionary in shown:
			_cell(grid, str(int(c.hz)) if int(c.get("hz", 0)) > 0 else "–", UiStyle.MUTED)


## A cell of the grid of the checks: the scene's name, the first of a line, or a check's.
func _cell(grid: GridContainer, text: String, color: Color) -> void:
	var l := UiStyle.label(text, color)
	if grid.get_child_count() % grid.columns == 0:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size.x = COLUMN
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid.add_child(l)


## «Запустить» says how many cases the runs turned on time and how long.
func _tell_start() -> void:
	var bench = menu.game.benchmark
	menu._asks.disarm()
	if bench.picked.is_empty():
		start.text = "[benchmark_none_picked]"
	else:
		var est: Array = bench.estimate(bench.picked)
		start.text = Lang.f("[benchmark_picked]", [est[0], est[1]])
	_works(start, bench.can_start() and not bench.picked.is_empty())


func _works(b: Button, on: bool) -> void:
	b.disabled = not on
	b.modulate.a = 1.0 if on else 0.4


## A case started or the run ended: the page shows it.
func _changed() -> void:
	if menu.visible and menu.page in ["bench", "analytics"]:
		menu._fill()
