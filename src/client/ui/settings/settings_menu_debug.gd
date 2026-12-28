extends "res://src/client/ui/settings/settings_menu_files.gd"
## The settings window's part (SettingsMenu) with «Отладка»: the journal's windows with their tabs copied and shared
## (DiagReport), the benchmark, the shader probe, what is drawn, the interface's gallery.

const Clipboard := preload("res://src/client/common/clipboard.gd")
const Share := preload("res://src/client/common/share.gd")
const PlayWindow := preload("res://src/client/ui/debug/play_window.gd")
const ShaderProbe := preload("res://src/client/view/shaders/shader_probe.gd")
## «Витрина интерфейса», loaded only when opened.
const GALLERY := "res://src/client/ui/debug/ui_gallery.gd"
const SCREEN_EFFECTS := "res://src/client/ui/settings/screen_effects.gd"
## Seconds a browser's copy is waited for after a copy button asked for another tap.
const COPY_WAIT := 30.0

var sections := {"settings": "game", "test": "world", "changes": "week", "analytics": "system", "details": "place"}
## «Скопировать» and «Поделиться» in the same row on the freezes' and the report page:
## the text of the page shown (shown_text).
var copy: Button
var shown_text := ""
var tab_text := ""
## «Как я играю» shown in place of this window (_open_play), null closed.
var play_window: PlayWindow = null
## «Сообщить о проблеме» on «Отметки»: the player's words and the button.
var mark_field: LineEdit
var mark: Button
## The shader probe running (ShaderProbe), null when none.
var _probe: Node = null
## The notes kept by their "id" (see section_rows), changed in place.
var _noted := {}


## Opens «Витрина интерфейса» (ui_gallery.gd, made when asked) over this window, which
## hides meanwhile (its rows would scroll under a finger dragged over the gallery).
## Returns the gallery.
func open_gallery() -> Control:
	var gallery: Control = load(GALLERY).new(game)
	# A system window: the world behind blurs (Hud.SYSTEM_MENU).
	gallery.add_to_group("system_menu")
	gallery.closed.connect(func() -> void: visible = true)
	visible = false
	get_parent().add_child(gallery)
	return gallery


## Opens «Эффекты экрана» (screen_effects.gd, made when asked) with the game running:
## this window and the pause menu close, as for the draw calls' count, so each effect is
## seen over the world as it plays. Returns the window.
func open_screen_effects() -> Control:
	_to_the_game()
	# One at a time: the one open goes, letting its effects go.
	for c in get_parent().get_children():
		if c.get_script() != null and (c.get_script() as Script).resource_path == SCREEN_EFFECTS:
			c.close()
	var w: Control = load(SCREEN_EFFECTS).new(game)
	get_parent().add_child(w)
	return w


## This window and the pause menu under it close: what was asked for shows in the game going on.
func _to_the_game() -> void:
	close()
	if get_tree().paused:
		game.hud.toggle_menu()


## The section «Отладка» of «Другое», there only with the player's consent
## (Settings.analytics): the windows of the journal (DiagReport), «Подробные данные» only
## with «Помощь в улучшении».
func diag_rows() -> Array:
	var s = game.settings
	if not s.analytics:
		return []
	var rows := [
		_section("chart", "[debug]"),
		{"action": "[analytics]", "about": "", "leads": true, "do": func() -> void: open("analytics", "settings")},
	]
	if s.improve:
		rows.append({"action": "[detailed_data]", "leads": true, "do": func() -> void: open("details", "settings")})
		rows.append({"action": "[how_i_play]", "about": "[how_i_play_about]", "leads": true, "do": _open_play})
	rows.append({"note": "[logs_stay_here]", "main": true})
	return rows


## «Как я играю» (PlayWindow) over the settings.
func _open_play() -> void:
	play_window = PlayWindow.new(DiagReport.PlayLog.of(game))
	play_window.add_to_group("system_menu")
	# In place of the settings, not over them: their letters would show through.
	hide()
	play_window.closed.connect(func() -> void:
		play_window = null
		show())
	get_parent().add_child(play_window)


## The `debug` tab: what is shown on screen, how the world is seen, the tools that look into the drawing (the picture's
## parts, the draw calls, the shader probe, the interface's gallery) or try the report of a freeze, and what cannot be
## undone (wiping all data).
func _debug_rows() -> Array:
	var s = game.settings
	return [
		_section("chart", "[on_screen]"),
		["[statistics]", ["[off]", "[on]"],
			func() -> int: return int(game.perf.visible),
			func(i: int) -> void:
				if game.perf.visible != (i == 1):
					game.hud.toggle_stats()],
		["[debug_hints]", ["[off]", "[on]"],
			func() -> int: return int(s.debug_tips),
			func(i: int) -> void: s.debug_tips = i == 1],
		["[animal_ai_debug]", ["[off]", "[on]"],
			func() -> int: return int(s.ai_debug),
			func(i: int) -> void: s.set_ai_debug(i == 1)],
		["[key_log]", ["[off]", "[on]"],
			func() -> int: return int(s.keys_log),
			func(i: int) -> void: s.keys_log = i == 1],
		_section("eye", "[look]"),
		["[level_overview]", ["±%d" % game.chunks.VIEW_REACH, "[all_n2]"],
			func() -> int: return int(s.free_view),
			func(i: int) -> void: s.free_view = i == 1],
		["[first_person_view]", ["[off]", "[on]"],
			func() -> int: return int(s.first_person),
			func(i: int) -> void: s.first_person = i == 1],
		["[perspective_view]", ["[off]", "30°", "50°", "70°"],
			func() -> int: return s.perspective,
			func(i: int) -> void: s.perspective = i],
		["[shadow_map]", Settings.SHADOW_MAPS.map(func(v: int) -> String: return str(v)),
			func() -> int: return s.shadow_map,
			func(i: int) -> void: s.set_shadow_map(i)],
		_section("hammer", "[tools]"),
		{"action": "[break_down_draw_calls]", "do": func() -> void:
			_to_the_game()
			game.draw_census.start()},
		{"action": "[what_is_drawn]", "leads": true, "do": func() -> void: open("parts")},
		{"action": "[shader_probe]", "leads": true, "do": _run_probe},
		{"action": "[shader_probe_again]", "do": func() -> void:
			ShaderProbe.clear()
			_run_probe(), "confirm": true},
		{"action": "[ui_gallery]", "do": func() -> void: open_gallery()},
		{"action": "[screen_effects]", "do": func() -> void: open_screen_effects()},
		{"action": "[reload_mod_data]", "do": func() -> void: s.reload_mods()},
		{"action": Lang.f("[try_the_report]", [roundi(game.perf.TRY_MS / 1000.0)]), "do": func() -> void:
			_to_the_game()
			game.perf.try_stall()},
		_section("trash", "[danger]"),
		{"action": "[clear_all_data]", "do": func() -> void: s.wipe_all(), "confirm": true},
	]


## Tab `key` of a window of the journal (`which`: "analytics" or "details", DiagReport): its
## paragraphs, «Отметки» with the field and the button of «Сообщить о проблеме», «Бенчмарк»
## with the last report. «Скопировать вкладку» takes the tab, «Скопировать всё» and
## «Поделиться» the whole window (DiagReport.page_text).
func _add_diag(which: String, key: String) -> void:
	tab_text = diag.tab_text(key, which)
	shown_text = diag.page_text(which)
	if key == "reports":
		_add_mark_field()
	var looks := {"ink": UiStyle.INK, "muted": UiStyle.MUTED, "danger": UiStyle.DANGER, "accent": UiStyle.ACCENT}
	for p: Array in diag.paragraphs(key):
		if p[1] == "strip":
			list.add_child(Kit.section("chart", p[0].trim_prefix("## "), p[0].trim_prefix("## ")))
		else:
			list.add_child(_paragraph(p[0], looks[p[1]]))


## «Сообщить о проблеме» on «Отметки»: a field for a few words and the button that marks the
## moment in the journal (DiagReport.mark), the window showing the mark at once.
func _add_mark_field() -> void:
	mark_field = Kit.field("[what_happened]", 0, 200)
	list.add_child(mark_field)
	mark = _add_action("[report_a_problem]", _mark_moment)


func _mark_moment() -> void:
	diag.mark(mark_field.text)
	_fill.call_deferred()


## «Что рисуется» (RenderToggles): a row for each part of the picture, shown or hidden,
## to find which of them draws a fault; «Показать всё» first.
func _add_parts() -> void:
	var toggles = game.render_toggles
	_add_action("[show_all]", func() -> void:
		toggles.show_all()
		refresh())
	_grid().add_child(_note("[what_is_drawn_note]"))
	for g: Array in toggles.groups():
		var name: String = g[0]
		_add_row(name, ["[shown]", "[hidden]"],
			func() -> int: return int(toggles.is_hidden(name)),
			func(i: int) -> void: toggles.set_hidden(name, i == 1))


## The section «Бенчмарк» of «Другое», with «Отладка» (the player's consent: the report is a
## tab of «Аналитика», DiagReport.tabs): what it does; the short checks, a button each on a second tap
## (BenchPlans.SHORT); the detailed runs (BenchPlans.KINDS: a switch each, any together) and «Запустить» on a second tap, or the case being timed while it
## runs (Benchmark).
func _bench_rows() -> Array:
	var bench = game.get("benchmark")
	if bench == null or not game.settings.analytics:
		return []
	if not bench.changed.is_connected(_bench_changed):
		bench.changed.connect(_bench_changed)
	var rows := [_section("gauge", "[benchmark]"), {"note": "[benchmark_note]"}]
	if bench.running:
		rows.append({"note": Lang.f("[benchmark_progress]", [bench.step, bench.steps]) + "\n" + bench.case_name})
	else:
		# The short checks apart from the detailed runs (the user's ask 2026-12-29), each by itself whatever is turned on below.
		rows.append(_section("clock", "[benchmark_short]"))
		for c: Array in bench.SHORT:
			rows.append({"action": c[1], "about": c[2], "confirm": true,
				"do": func() -> void: bench.run([c[0]]), "works": bench.can_start(), "id": "bench_" + c[0]})
		rows.append(_section("chart", "[benchmark_long]"))
		# Which runs, any of them together (the user's asks 2026-12-13): a switch each, what it times under it, then how
		# many cases those turned on time and about how long.
		for i in bench.KINDS.size():
			var k: String = bench.KINDS[i]
			rows.append([bench.KIND_NAMES[i], ["[off]", "[on]"],
				func() -> int: return int(bench.is_picked(k)),
				func(on: int) -> void:
					bench.pick(k, on == 1)
					_bench_picked(), "", Callable(), bench.KIND_NOTES[i]])
		rows.append({"note": _bench_count(), "id": "bench_count"})
		rows.append({"action": "[run_benchmark]", "do": func() -> void: bench.run(bench.picked), "confirm": true,
			"works": bench.can_start() and not bench.picked.is_empty(), "id": "bench_run"})
	return rows


## What the runs turned on in «Бенчмарк» time: how many cases and about how long (Benchmark.estimate).
func _bench_count() -> String:
	var bench = game.benchmark
	if bench.picked.is_empty():
		return "[benchmark_none_picked]"
	var est: Array = bench.estimate(bench.picked)
	return Lang.f("[benchmark_picked]", [est[0], est[1]])


## A run turned on or off in «Бенчмарк»: the count under the switches and «Запустить» follow it, the page not made
## anew (it would scroll back to its top).
func _bench_picked() -> void:
	var note: Label = _noted.get("bench_count")
	if note != null and is_instance_valid(note):
		note.text = _bench_count()
	var b: Button = _actions.get("bench_run")
	var bench = game.benchmark
	if b != null and is_instance_valid(b):
		b.disabled = not bench.can_start() or bench.picked.is_empty()
		b.modulate.a = 0.4 if b.disabled else 1.0


## The last benchmark's report: its tab of «Аналитика», «Назад» to «Другое», where it was
## started (Benchmark, at the end of a run).
func show_benchmark() -> void:
	sections["settings"] = "other"
	sections["analytics"] = "bench"
	open("analytics" if game.settings.analytics else "settings", "settings")


## A case started or the run ended: «Другое» shows it, «Аналитика» its tab.
func _bench_changed() -> void:
	if visible and (page == "settings" and sections.settings == "other" or page == "analytics"):
		_fill()


## «Очистить» on a tab of the journal's windows (DiagReport.CLEARS).
func _clear_tab() -> void:
	if diag == null:
		diag = DiagReport.new(game)
	diag.clear(sections[page])
	_asks.disarm()
	_fill()


## «Проверка шейдеров»: draws the shaders one at a time (ShaderProbe), going on after
## the step the last run crashed on; its page shows each step as it ends.
func _run_probe() -> void:
	if _probe == null:
		_probe = ShaderProbe.new()
		_probe.stepped.connect(_probe_stepped)
		_probe.finished.connect(_probe_stepped)
		_probe.tree_exited.connect(func() -> void: _probe = null)
		game.add_child(_probe)
	open("probe", "test")


func _probe_stepped() -> void:
	if visible and page == "probe":
		_fill()


## «Скопировать»: the text of the page shown into the clipboard.
func _copy_shown() -> void:
	_copy_text(copy, shown_text)


## Puts `text` into the clipboard; button `b` says so, green. A browser that let no copy
## through at once copies at the next tap on the page (Clipboard): the button asks for it
## and turns green once the text is there.
func _copy_text(b: Button, text: String) -> void:
	if Clipboard.copy(text):
		_copied(b)
		return
	b.text = "[copy_tap_again]"
	UiStyle.succeed(b, false)
	_wait_copied(b, COPY_WAIT)


func _wait_copied(b: Button, left: float) -> void:
	if not is_instance_valid(b) or b.text != "[copy_tap_again]" or left <= 0.0:
		return
	if Clipboard.copied():
		_copied(b)
		return
	get_tree().create_timer(0.2).timeout.connect(_wait_copied.bind(b, left - 0.2))


func _copied(b: Button) -> void:
	b.text = "[copied]"
	UiStyle.succeed(b, true)


## «Поделиться» («Скачать отчёт»): the whole report of the window shown to the phone's sharing as a file
## (another app may keep only the beginning of a long message), as words where no file could be lent.
func _share_shown() -> void:
	if not Share.file(shown_text, diag.file_name(page)):
		Share.text(shown_text)
