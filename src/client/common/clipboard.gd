extends RefCounted
## Text put into the device's clipboard («Скопировать», «Скопировать всё», a server's
## address). Off the web the engine's DisplayServer.clipboard_set does it. In a browser
## the engine's way (navigator.clipboard.writeText, a frame after the tap) failed most of the
## time in a phone's browser (MIUI Browser, Chromium 135, 2026-12-04): a page may write the
## clipboard only while the browser counts a tap as just made, and some browsers count only
## the tap's own handler. So the page copies three ways, the first that works:
## 1. at once, through a hidden text area selected and `document.execCommand("copy")`,
##    which answers whether it copied;
## 2. otherwise `navigator.clipboard.writeText`, which answers later;
## 3. if that fails too, the text waits for the next finger lifted, click or key on the page
##    and is copied inside that event's own handler, where every browser allows it; the
##    button asks for that tap ([copy_tap_again]).
## copy() answers whether the text is in the clipboard already; copied() tells, for the last
## text, whether it got there since (the button turns to [copied] then).
## Text is read from it too (a melody pasted, MusicWindow): ask_paste() asks, paste_state()
## tells when it came (or that it will not: a browser without the clipboard's reading, or
## one the player did not let), pasted_text() gives it. Off the web the engine reads it at once.

## The page's part (strict, no `arguments`: CLAUDE.md): `window.cloeverden_clip.copy(text)`
## returns 1 when copied at once; `done` is 1 once the last text is in the clipboard.
const JS := """
(function () {
	'use strict';
	if (window.cloeverden_clip) {
		return;
	}
	var me = { done: 0, waiting: null, last: null, at: 0 };
	function got(text) {
		me.waiting = null;
		me.done = 1;
		me.last = text;
		me.at = Date.now();
	}
	function by_command(text) {
		var was = document.activeElement;
		var area = document.createElement('textarea');
		area.value = text;
		area.setAttribute('readonly', '');
		area.setAttribute('aria-hidden', 'true');
		area.style.position = 'fixed';
		area.style.left = '-9999px';
		area.style.top = '0px';
		area.style.opacity = '0';
		area.style.fontSize = '16px';
		document.body.appendChild(area);
		var ok = false;
		try {
			area.focus({ preventScroll: true });
			area.select();
			area.setSelectionRange(0, text.length);
			ok = document.execCommand('copy');
		} catch (e) {
			ok = false;
		}
		area.remove();
		if (was && was !== document.body && typeof was.focus === 'function') {
			was.focus({ preventScroll: true });
		}
		return ok;
	}
	function later(evt) {
		if (me.waiting === null) {
			return;
		}
		var text = me.waiting;
		if (by_command(text)) {
			got(text);
			return;
		}
		if (navigator.clipboard && navigator.clipboard.writeText) {
			navigator.clipboard.writeText(text).then(function () {
				if (me.waiting === text) {
					got(text);
				}
			}).catch(function () {});
		}
	}
	['touchend', 'mouseup', 'keyup'].forEach(function (name) {
		document.addEventListener(name, later, true);
	});
	me.copy = function (text) {
		// The tap that asked again copied the text in its own handler a moment ago, before
		// the button heard it.
		if (me.last === text && Date.now() - me.at < 2000) {
			me.done = 1;
			return 1;
		}
		me.done = 0;
		me.waiting = null;
		// The keyboard's hidden input keeps the page's focus: a text area taking it would
		// close the keyboard, so then only the clipboard's own call is tried at once.
		var typing = document.activeElement && document.activeElement.tagName !== 'CANVAS'
			&& document.activeElement !== document.body;
		if (!typing && by_command(text)) {
			got(text);
			return 1;
		}
		me.waiting = text;
		if (navigator.clipboard && navigator.clipboard.writeText) {
			navigator.clipboard.writeText(text).then(function () {
				if (me.waiting === text) {
					got(text);
				}
			}).catch(function () {});
		}
		return 0;
	};
	window.cloeverden_clip = me;
})();
"""

static var _clip = null

## What became of ask_paste(): waiting, the text came, no text will come.
const PASTE_WAITING := 0
const PASTE_GOT := 1
const PASTE_FAILED := 2
## The page's part of the reading (strict, no `arguments`): `window.cloeverden_paste`, its
## `state` one of the above, `text` what came.
const PASTE_JS := """
(function () {
	'use strict';
	var me = window.cloeverden_paste || { state: 0, text: '' };
	window.cloeverden_paste = me;
	me.state = 0;
	me.text = '';
	if (!navigator.clipboard || typeof navigator.clipboard.readText !== 'function') {
		me.state = 2;
		return;
	}
	navigator.clipboard.readText().then(function (text) {
		me.text = text;
		me.state = 1;
	}).catch(function () {
		me.state = 2;
	});
})();
"""
static var _paste_state := PASTE_FAILED
static var _paste_text := ""
static var _paste = null


## Asks the clipboard for its text (paste_state() tells when it came).
static func ask_paste() -> void:
	if not OS.has_feature("web"):
		_paste_text = DisplayServer.clipboard_get()
		_paste_state = PASTE_GOT if _paste_text != "" else PASTE_FAILED
		return
	JavaScriptBridge.eval(PASTE_JS, true)
	_paste = JavaScriptBridge.get_interface("cloeverden_paste")
	_paste_state = PASTE_WAITING if _paste != null else PASTE_FAILED


## What became of the last ask_paste(): PASTE_WAITING, PASTE_GOT or PASTE_FAILED.
static func paste_state() -> int:
	if OS.has_feature("web") and _paste != null and _paste_state == PASTE_WAITING:
		var state := int(_paste.state)
		if state == PASTE_GOT:
			_paste_text = str(_paste.text)
		_paste_state = state
	return _paste_state


## The text the last ask_paste() got.
static func pasted_text() -> String:
	return _paste_text


## Puts `text` into the clipboard; true when it is there at once (off the web always).
static func copy(text: String) -> bool:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		return true
	_ready_page()
	if _clip == null:
		DisplayServer.clipboard_set(text)
		return true
	return int(_clip.copy(text)) == 1


## Whether the last text copy() was given is in the clipboard by now.
static func copied() -> bool:
	if _clip == null:
		return true
	return int(_clip.done) == 1


static func _ready_page() -> void:
	if _clip != null:
		return
	JavaScriptBridge.eval(JS, true)
	_clip = JavaScriptBridge.get_interface("cloeverden_clip")
