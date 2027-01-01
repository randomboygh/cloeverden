extends RefCounted
## What a text field (text_field.gd) puts into the browser's page. A script of its own, loaded on the web alone.

## Counts the page's tab switches and the keyboard's writings into its input (cut at `most` letters, 0 any), and tells
## whether the keyboard is up: the visible area lower than the tallest seen at this width (strict, no `arguments`:
## CLAUDE.md).
const TABS := """
(function () {
	'use strict';
	if (window.cloeverden_tabs) {
		return;
	}
	var me = { gen: 0, typed: 0, most: 0, up: false, tall: 0, wide: 0 };
	document.addEventListener('visibilitychange', function () {
		me.gen += 1;
	});
	document.addEventListener('input', function (e) {
		me.typed += 1;
		// Before the engine reads it: a page pasted there would hold the game (TextBox).
		if (me.most > 0 && e.target && typeof e.target.value === 'string' && e.target.value.length > me.most) {
			e.target.value = e.target.value.slice(0, me.most);
		}
	}, true);
	function seen() {
		var v = window.visualViewport;
		return v ? v.height : window.innerHeight;
	}
	function check() {
		if (window.innerWidth !== me.wide) {
			me.wide = window.innerWidth;
			me.tall = 0;
		}
		var h = seen();
		if (h > me.tall) {
			me.tall = h;
		}
		me.up = h < me.tall * 0.85;
	}
	if (window.visualViewport) {
		window.visualViewport.addEventListener('resize', check);
	}
	window.addEventListener('resize', check);
	check();
	window.cloeverden_tabs = me;
})();
"""
