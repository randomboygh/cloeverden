extends RefCounted
## The game sent to the background: the browser's tab hidden (another tab, another app on
## a phone, the screen locked), the Android app gone behind another, the PC window left for
## another. Away, nothing of the game is heard (the Master bus muted: the browser plays its
## loops itself, without the engine's frames), and a game on this device stops under its
## pause menu, which waits for the player when they come back (not over the death screen,
## which waits itself; not when «Пауза при потере фокуса» is off; not while the benchmark
## runs, which leaves the time away out itself). A server game goes on without the player:
## only its sound goes, the connection stays.
##
## What tells: the browser's `visibilitychange` (PAGE; the canvas losing focus is no
## leaving, a tap on the address bar or the keyboard's input takes it), Android's
## APPLICATION_PAUSED/RESUMED (focus goes with the notification shade too), a PC's window
## focus (APPLICATION_FOCUS_OUT/IN). `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")

## The page tells the game when it is hidden and shown again (strict, no `arguments`:
## CLAUDE.md). Added before the save's own listener (SaveGame.PAGE), so the pause menu,
## which saves, opens before the save is written to the browser's store.
const PAGE := """
(function () {
	'use strict';
	if (window.cloeverden_away) {
		return;
	}
	var me = { changed: null };
	document.addEventListener('visibilitychange', function () {
		if (me.changed) {
			me.changed(document.visibilityState === 'hidden' ? 1 : 0);
		}
	});
	window.cloeverden_away = me;
})();
"""

var game
## The game is in the background now.
var away := false
## When it went there last (Time.get_ticks_msec) and the time it spent there before (ms): time_away.
var _gone_at := 0
var _away_ms := 0
## The page's call (PAGE), kept while this is.
var _on_page = null


func _init(g) -> void:
	game = g
	if OS.has_feature("web"):
		JavaScriptBridge.eval(PAGE, true)
		_on_page = JavaScriptBridge.create_callback(_page_changed)
		JavaScriptBridge.get_interface("cloeverden_away").changed = _on_page


## Main's notifications: the app's or the window's going and coming back (not in the
## browser, whose page tells by itself).
func notify(what: int) -> void:
	if OS.has_feature("web"):
		return
	var phone := OS.has_feature("android")
	if what == (Node.NOTIFICATION_APPLICATION_PAUSED if phone else Node.NOTIFICATION_APPLICATION_FOCUS_OUT):
		set_away(true)
	elif what == (Node.NOTIFICATION_APPLICATION_RESUMED if phone else Node.NOTIFICATION_APPLICATION_FOCUS_IN):
		set_away(false)


func _page_changed(args: Array) -> void:
	set_away(not args.is_empty() and int(args[0]) == 1)


## The game went to the background (`on`) or came back from it.
func set_away(on: bool) -> void:
	if on == away:
		return
	away = on
	if on:
		_gone_at = Time.get_ticks_msec()
	else:
		_away_ms += Time.get_ticks_msec() - _gone_at
	AudioServer.set_bus_mute(0, on)
	# No building of the world over the time away in the first frame back.
	var chunks = game.get("chunks")
	if chunks != null:
		chunks.forget_gap()
	# Nor is that frame a freeze: the statistics count the frames under the pause menu too, and a browser tells of
	# coming back here alone (Main's notifications do elsewhere).
	var perf = game.get("perf")
	if not on and perf != null:
		perf.away()
	Journal.info("app", "sent to the background: muted" if on else "back from the background: sound on")
	# The others see it before a hidden page stops drawing frames (PresenceWatch).
	var presence = game.get("presence")
	if presence != null:
		presence.step(true)
	if on:
		_pause()


## The time the game has spent in the background so far, ms, the time away now included: a benchmark's case or
## wait goes on after it (Benchmark._measure).
func time_away() -> int:
	return _away_ms + (Time.get_ticks_msec() - _gone_at if away else 0)


## Opens the pause menu over a game on this device in the world (the menu stops it and
## saves); not over another window that already stopped it, nor in a server game.
func _pause() -> void:
	if game.host == null or not game.ready_to_play or game.hud == null or game.get_tree() == null:
		return
	# Turned off in «Настройки → Игра» (the sound still goes).
	if game.settings != null and not game.settings.value("pause_away", true):
		return
	# Not over a benchmark run: under the menu it stood, the shaders it was building waiting for the game's frames
	# (a PC's first start after an update, the window left during a 15 s frame, 2026-12-16); its line stops it, and it
	# times its cases without the time away (Benchmark._measure).
	var bench = game.get("benchmark")
	if bench != null and bench.running:
		Journal.info("app", "the benchmark goes on while the game is in the background")
		return
	if game.get_tree().paused:
		return
	var menu = game.get("menu")
	if menu != null and menu.is_open:
		return
	# The death screen stands in for it: the game already waits there (DeathScreen.holds).
	if game.death_screen != null and game.death_screen.visible:
		return
	Journal.info("app", "the game paused while in the background")
	game.hud.toggle_menu()
