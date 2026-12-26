extends RefCounted
## How the phone is held: the way things fall, in the phone's own axes, for what shines by its tilt (the frost on the
## screen's glass, AirEffects). The Android app tells it by itself (project.godot `sensors/enable_gravity`); in a phone's
## browser the page listens for it (`devicemotion`), only while somebody asks: `listen(true)` .. `listen(false)`. An
## iPhone's browser tells it only once its owner was asked, which the game does not do, so there, as on a PC, there is none,
## and what shines moves by itself. (Chrome has the question too, `requestPermission`, and tells without it.)

## Listens on the page, the last word kept in `cloeTilt`; a second call listens no twice.
const LISTEN := """(function () {
	'use strict';
	var kept = window.cloeTilt;
	if (!kept) {
		kept = window.cloeTilt = { x: 0, y: 0, z: 0, on: false };
		kept.hear = function (e) {
			var g = e.accelerationIncludingGravity;
			if (g && g.x !== null) {
				kept.x = g.x;
				kept.y = g.y;
				kept.z = g.z;
			}
		};
	}
	if (!kept.on && window.DeviceMotionEvent) {
		kept.on = true;
		window.addEventListener('devicemotion', kept.hear);
	}
})()"""
const DEAF := """(function () {
	'use strict';
	var kept = window.cloeTilt;
	if (kept && kept.on) {
		kept.on = false;
		kept.x = kept.y = kept.z = 0;
		window.removeEventListener('devicemotion', kept.hear);
	}
})()"""

static var _listens := false
static var _page: JavaScriptObject


## Begins or ends listening to the page's sensor (nothing outside a browser).
static func listen(on: bool) -> void:
	if on == _listens:
		return
	_listens = on
	if OS.has_feature("web"):
		JavaScriptBridge.eval(LISTEN if on else DEAF, true)
		_page = JavaScriptBridge.get_interface("cloeTilt") if on else null


## The way down in the phone's axes, one long; ZERO where nothing tells it.
static func down() -> Vector3:
	var g := Vector3.ZERO
	if _page != null:
		g = Vector3(float(_page.x), float(_page.y), float(_page.z))
	elif not OS.has_feature("web"):
		g = Input.get_gravity()
	return g.normalized() if g.length_squared() > 1.0 else Vector3.ZERO
