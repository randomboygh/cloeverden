extends RefCounted
## Text handed to the phone's own «Поделиться» (the debug windows' report, a melody): in a
## browser `navigator.share`, in the Android app the system chooser (Intent.ACTION_SEND through
## JavaClassWrapper). Elsewhere there is nothing to share with, so available() is false and a
## button for it stays hidden. Callers: available() to show the button, text() on its tap.

const Journal := preload("res://src/shared/log/journal.gd")

const SEND := "android.intent.action.SEND"
const EXTRA_TEXT := "android.intent.extra.TEXT"


## Whether this device can share text.
static func available() -> bool:
	if OS.has_feature("web"):
		return int(JavaScriptBridge.eval("typeof navigator.share === 'function' ? 1 : 0", true)) == 1
	return OS.has_feature("android") and Engine.has_singleton("AndroidRuntime")


## Opens the sharing of `shared`; whether it was asked for (the player may still cancel it).
static func text(shared: String) -> bool:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("navigator.share({text: %s}).catch(function () {})" % JSON.stringify(shared), true)
		return true
	if not available():
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if _failed("the activity", activity):
		return false
	var intent = JavaClassWrapper.wrap("android.content.Intent").call("Intent", SEND)
	if _failed("the sharing intent", intent):
		return false
	intent.setType("text/plain")
	intent.putExtra(EXTRA_TEXT, shared)
	if _failed("the sharing text", true):
		return false
	var chooser = JavaClassWrapper.wrap("android.content.Intent").createChooser(intent, "")
	if _failed("the chooser", chooser):
		return false
	activity.startActivity(chooser)
	return not _failed("opening the chooser", true)


## Whether the last call into Java threw (or gave nothing, `value` null); writes what to the journal.
static func _failed(what: String, value) -> bool:
	var thrown = JavaClassWrapper.get_exception()
	if thrown == null and value != null:
		return false
	Journal.warn("ui", "share: %s failed: %s" % [what, thrown.toString() if thrown != null else "nothing came"])
	return true
