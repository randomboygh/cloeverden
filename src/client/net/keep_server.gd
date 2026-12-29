extends Node
## PROTOTYPE (2п item 8, 2ж item 9). A server made in the Android app goes on while the app is in the background: a
## foreground service of the APK (prototype/android-server/ServerService.java) keeps the process and steps the engine
## there. Without the service in the APK (the usual build) nothing here does anything. Under the tree's root, one a run.

const Journal := preload("res://src/shared/log/journal.gd")

const SERVICE := "io.github.randomboygh.cloeverden.ServerService"
## The tunnel's program in the APK: Android lets an app run one only from among its native libraries.
const CLOUDFLARED := "libcloudflared.so"
## Seconds between two lines of the journal on how the server gets on in the background.
const TELL_EVERY := 60.0

static var one: Node = null

var _service: JavaClass
var _activity: JavaObject
## The server kept, null while there is none.
var _kept: Node = null
## Its number, 0 for none: a node that was freed is no longer told from none by itself.
var _id := 0
var _away := false
var _gone_at := 0
var _told_at := 0
var _last := 0
var _steps := 0
## The longest wait between two steps in the background, ms.
var _gap := 0


## Has it for this run where the APK holds the service.
static func watch(root: Node) -> void:
	if one != null or not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return
	var service: JavaClass = JavaClassWrapper.wrap(SERVICE)
	if service == null or JavaClassWrapper.get_exception() != null:
		return
	one = load("res://src/client/net/keep_server.gd").new()
	one._service = service
	one._activity = Engine.get_singleton("AndroidRuntime").getActivity()
	one.process_mode = PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(one)


## The cloudflared the APK holds, "" for none.
static func cloudflared() -> String:
	if one == null:
		return ""
	return str(one._service.program(one._activity, CLOUDFLARED))


## `hosted` is the server made here now, null when it is gone.
func keep(hosted: Node) -> void:
	var id := hosted.get_instance_id() if hosted != null else 0
	if id == _id:
		return
	_id = id
	_kept = hosted
	if hosted == null:
		_service.end(_activity)
		Journal.info("server", "background service: ended")
		return
	var why := str(_service.begin(_activity, "Cloeverden", "Сервер работает в фоне", "Остановить"))
	Journal.info("server", "background service: started" if why == "" else "background service: " + why)


## Whether the server goes on in the background now: the game's own frame then only keeps its connection.
func away() -> bool:
	return _away


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and _id != 0 and not _away:
		_away = true
		RenderingServer.render_loop_enabled = false
		_gone_at = Time.get_ticks_msec()
		_told_at = _gone_at
		_last = _gone_at
		_steps = 0
		_gap = 0
		_service.setAway(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED and _away:
		_service.setAway(false)
		_away = false
		RenderingServer.render_loop_enabled = true
		_tell("back")


func _process(_delta: float) -> void:
	if _id != 0 and not is_instance_valid(_kept):
		keep(null)
	if _id == 0:
		return
	if _service.stopAsked():
		_kept.command("stop")
	if not _away:
		return
	var now := Time.get_ticks_msec()
	_steps += 1
	_gap = maxi(_gap, now - _last)
	_last = now
	if now - _told_at >= TELL_EVERY * 1000.0:
		_told_at = now
		_tell("in the background")
		Journal.flush(true)


func _tell(when: String) -> void:
	var s := (Time.get_ticks_msec() - _gone_at) / 1000.0
	var tunnel: Dictionary = _kept.tunnel.told() if is_instance_valid(_kept) and _kept.tunnel != null else {}
	Journal.info("server", "%s: %d s, %d steps (%.1f a second), longest wait %d ms, battery %s, tunnel %s, addresses %d, %s" % [when, s, _steps, _steps / maxf(s, 0.1),
		_gap, str(_service.battery(_activity)), tunnel.get("state", "none"), int(tunnel.get("links", 0)), _service.failed() if str(_service.failed()) != "" else "service up"], true)
