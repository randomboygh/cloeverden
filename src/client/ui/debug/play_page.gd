extends "res://src/client/ui/debug/load_sheet.gd"
## «Как я играю»: what PlayLog counted, told to the player themselves: how long they have played, what the time goes to,
## when each thing was first done, what was hard and what is still untried.

const PlayLog := preload("res://src/client/game/play_log.gd")
const DeathScreen := preload("res://src/client/ui/hud/death_screen.gd")

## The rows shown of what the time goes to, and of what was refused.
const MOST_DEEDS := 8
const MOST_REFUSED := 3


func _init(log: PlayLog) -> void:
	super()
	var d := log.data
	var all := log.played()
	add_child(Kit.section("clock", "", "[play_all]"))
	_group([["all", "[play_time]"], ["visits", "[play_visits]"], ["usual", "[play_usual]"]])
	_put("all", spent(all))
	_put("visits", str(d.visits.size()))
	_put("usual", spent(all / maxi(d.visits.size(), 1)))
	add_child(Kit.section("chart", "", "[play_time_goes]"))
	var times := log.times().filter(func(t: Array) -> bool: return t[0] in PlayLog.DEEDS).slice(0, MOST_DEEDS)
	if times.is_empty():
		add_child(Kit.note("[play_nothing_yet]", WIDTH))
	else:
		var table := _table(6)
		var bars := times.map(func(t: Array) -> Array: return _bar(name_of(t[0]), table, UiStyle.MUTED if t[0] in PlayLog.BETWEEN else UiStyle.ACCENT))
		_show_bars(bars, times.map(func(t: Array) -> float: return t[1] / all), LEAST, percent)
		add_child(table)
	var firsts := PlayLog.FIRSTS.filter(func(f: String) -> bool: return d.first.has(f))
	if not firsts.is_empty():
		add_child(Kit.section("flag", "", "[play_firsts]"))
		firsts.sort_custom(func(a: String, b: String) -> bool: return d.first[a] < d.first[b])
		_group(firsts.map(func(f: String) -> Array: return [f, "[play_first_%s]" % f]))
		for f: String in firsts:
			_put(f, spent(d.first[f]))
	var hard := log.died().map(func(c: Array) -> Array: return [Lang.f("[play_died]", [DeathScreen.cause_word(c[0])]), c[1]])
	hard += log.refused().slice(0, MOST_REFUSED).map(func(r: Array) -> Array: return [Lang.t(r[0]).replace("%s", "…").replace("%d", "…"), r[1]])
	if not hard.is_empty():
		add_child(Kit.section("warning", "", "[play_hard]"))
		var lines := []
		for i in hard.size():
			lines.append(["hard%d" % i, hard[i][0]])
		_group(lines)
		for i in hard.size():
			_put("hard%d" % i, "×%d" % hard[i][1])
	var rest := log.untried()
	if not rest.is_empty():
		add_child(Kit.section("star", "", "[play_untried]"))
		add_child(Kit.note(", ".join(rest.map(func(u: String) -> String: return Lang.t(name_of(u)))), WIDTH, UiStyle.INK))
	add_child(Kit.note("[play_stays_here]", WIDTH))


## A bar is as long as its part of the longest one, or of this share when none is as long.
const LEAST := 0.05


static func name_of(deed: String) -> String:
	return "[play_do_%s]" % deed


static func spent(s: float) -> String:
	return Lang.f("[h_min]", [int(s) / 3600, int(s) / 60 % 60]) if s >= 3600.0 else (Lang.f("[min]", [int(s) / 60]) if s >= 60.0 else Lang.f("[s]", [int(s)]))
