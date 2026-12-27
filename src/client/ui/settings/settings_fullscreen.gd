extends "res://src/client/ui/settings/settings_apply.gd"
## Game settings, part 4 (see settings.gd): the full screen, on a computer and through
## the browser's JavaScript; the computer's window and vsync.

## The `vsync` setting last given to the window (-1 none yet).
var _vsync_given := -1


## Whether to offer the full screen here: a computer's window, or a browser (all but
## Safari on an iPhone, which has no way for a page to hide its bars). Some phone
## browsers keep the way to it hidden, so in a browser the row is always there and a
## refusal is told when it is tried (see set_fullscreen).
func can_fullscreen() -> bool:
	if OS.has_feature("web"):
		return not OS.has_feature("web_ios") or _fullscreen_api()
	return not OS.has_feature("mobile")


## Whether the browser has a way for the page to fill the screen; some phone browsers
## have only the older webkit names.
func _fullscreen_api() -> bool:
	# The browser hands a JS boolean back as an int; int == bool is a runtime error.
	return int(JavaScriptBridge.eval("""(function () {
		var e = document.documentElement;
		return document.fullscreenEnabled || document.webkitFullscreenEnabled
			|| e.requestFullscreen || e.webkitRequestFullscreen ? 1 : 0;
	})()""", true)) == 1


func fullscreen() -> bool:
	if OS.has_feature("web"):
		# The browser goes full screen a moment after it is asked.
		if Time.get_ticks_msec() - _fullscreen_asked < 1500:
			return _fullscreen_wanted
		return int(JavaScriptBridge.eval("document.fullscreenElement || document.webkitFullscreenElement ? 1 : 0", true)) == 1
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## Not saved: a browser lets a page take the whole screen only right after a tap. The
## game reads the tap a frame after the browser has passed it on, which a strict
## browser does not count, so the page also asks again when the finger is lifted (or
## at the next tap, when it was lifted already). Some phone browsers turn the screen to
## landscape for a page that fills it, so the screen is kept the way it was held.
## A toast tells when the browser has no full screen or refused it inside a tap.
func set_fullscreen(on: bool) -> void:
	if OS.has_feature("web"):
		_fullscreen_wanted = on
		_fullscreen_asked = Time.get_ticks_msec()
		JavaScriptBridge.eval("""(function (on) {
			var e = document.documentElement;
			var full = function () { return document.fullscreenElement || document.webkitFullscreenElement; };
			var o = screen.orientation;
			if (!window.cloeverden_fullscreen) {
				window.cloeverden_fullscreen = {state: '', held: ''};
				var changed = function () {
					var f = window.cloeverden_fullscreen;
					if (full() && o && o.lock && f.held) {
						try { var p = o.lock(f.held); if (p && p.catch) p.catch(function () {}); } catch (x) {}
					}
				};
				document.addEventListener('fullscreenchange', changed);
				document.addEventListener('webkitfullscreenchange', changed);
			}
			var f = window.cloeverden_fullscreen;
			if (on) {
				var ask = e.requestFullscreen || e.webkitRequestFullscreen;
				f.state = ask ? 'asked' : 'none';
				f.held = o && o.type ? (o.type.indexOf('portrait') == 0 ? 'portrait' : 'landscape') : '';
				var go = function (tap) {
					if (!ask || full()) return;
					try {
						var p = ask.call(e);
						if (p && p.catch) p.catch(function () { if (tap && !full()) f.state = 'refused'; });
					} catch (x) { if (tap) f.state = 'refused'; }
				};
				go(false);
				['pointerup', 'touchend', 'mouseup'].forEach(function (k) {
					document.addEventListener(k, function () { go(true); }, {once: true, capture: true});
				});
			} else {
				f.state = '';
				if (o && o.unlock) { try { o.unlock(); } catch (x) {} }
				var back = document.exitFullscreen || document.webkitExitFullscreen;
				if (back && full()) back.call(document);
			}
		})(%s)""" % ("true" if on else "false"), true)
		if on:
			game.get_tree().create_timer(FULLSCREEN_WAIT).timeout.connect(_check_fullscreen)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


## Tells the player when the browser has no full screen or refused it after a tap;
## a request still waiting for the next tap is not a refusal.
func _check_fullscreen() -> void:
	if not _fullscreen_wanted or fullscreen() or game.hud == null:
		return
	var state = JavaScriptBridge.eval("window.cloeverden_fullscreen ? window.cloeverden_fullscreen.state : ''", true)
	if state in ["none", "refused"]:
		game.hud.toast("[the_browser_didnt_give_the]")


## Whether the computer's window can be a window, a frameless window or full screen (a
## browser and a phone have the on/off full screen instead).
func can_window_mode() -> bool:
	return not OS.has_feature("web") and not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


## The computer's vsync as the `vsync` setting says (VSYNC_MODES). Only a change is given, so a benchmark case that
## turns vsync off for its timing (Benchmark) is not turned back by an apply on the way.
func set_vsync(mode: int) -> void:
	if not can_window_mode() or mode == _vsync_given:
		return
	_vsync_given = mode
	DisplayServer.window_set_vsync_mode(VSYNC_MODES[mode])


## The computer's window as the `window_mode` setting says: 0 with its frame, 1 without
## a frame over the whole screen of the window, 2 full screen. Touches nothing when the
## window is as asked, so `apply` may call it often.
func set_window_mode(mode: int) -> void:
	if not can_window_mode():
		return
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	var bare := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	if mode == 2:
		if not full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if mode == 1:
		if bare and not full:
			return
		var screen := DisplayServer.window_get_current_screen()
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_position(DisplayServer.screen_get_position(screen))
		DisplayServer.window_set_size(DisplayServer.screen_get_size(screen))
	elif bare:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
