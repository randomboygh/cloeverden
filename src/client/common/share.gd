extends RefCounted
## Text handed to the phone's own «Поделиться» (the debug windows' report, a melody), a
## picture (the photo mode's, image) and a file of the phone's shared storage (a world given away, stored; in the Android app alone): in a
## browser `navigator.share`, in the Android app the system chooser (Intent.ACTION_SEND through
## JavaClassWrapper). Elsewhere there is nothing to share with, so available() is false and a
## button for it stays hidden. Callers: available() to show the button, text() on its tap.

const Journal := preload("res://src/shared/log/journal.gd")

const SEND := "android.intent.action.SEND"
const EXTRA_TEXT := "android.intent.extra.TEXT"
const EXTRA_STREAM := "android.intent.extra.STREAM"
## Intent.FLAG_GRANT_READ_URI_PERMISSION: the app picked may read the picture shared.
const GRANT_READ := 1
## The page's part for a picture: its bytes as base64 made into a file handed to navigator.share
## (a phone's browser; a tap's activation still holds when the game's frame calls it).
const PAGE_IMAGE := """(function (data, name) {
	'use strict';
	var bin = atob(data);
	var bytes = new Uint8Array(bin.length);
	for (var i = 0; i < bin.length; i++) { bytes[i] = bin.charCodeAt(i); }
	var file = new File([bytes], name, {type: 'image/png'});
	if (navigator.canShare && navigator.canShare({files: [file]})) {
		navigator.share({files: [file]}).catch(function () {});
	}
})(%s, %s);"""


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


## Whether this device can share a picture (images_available: a browser that shares files, the
## Android app).
static func images_available() -> bool:
	if OS.has_feature("web"):
		return int(JavaScriptBridge.eval("(typeof navigator.canShare === 'function' && typeof File === 'function') ? 1 : 0", true)) == 1
	return OS.has_feature("android") and Engine.has_singleton("AndroidRuntime")


## Opens the sharing of a picture: in the browser `png` (its bytes) named `name`, on Android the
## picture already in the shared storage at `uri` (a Java Uri, AndroidFiles.to_pictures). Whether
## it was asked for.
static func image(png: PackedByteArray, name: String, uri: Variant = null) -> bool:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(PAGE_IMAGE % [JSON.stringify(Marshalls.raw_to_base64(png)), JSON.stringify(name)], true)
		return true
	return stored(uri, "image/png")


## Opens the sharing of a file of type `mime` in the phone's shared storage at `uri` (a Java Uri,
## AndroidFiles.to_downloads, to_pictures), in the Android app alone; whether it was asked for.
static func stored(uri: Variant, mime: String) -> bool:
	if OS.has_feature("web") or not available() or uri == null:
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if _failed("the activity", activity):
		return false
	var intent = JavaClassWrapper.wrap("android.content.Intent").call("Intent", SEND)
	if _failed("the sharing intent", intent):
		return false
	intent.setType(mime)
	intent.putExtra(EXTRA_STREAM, uri)
	intent.addFlags(GRANT_READ)
	if _failed("the shared file", true):
		return false
	var chooser = JavaClassWrapper.wrap("android.content.Intent").createChooser(intent, "")
	if _failed("the chooser", chooser):
		return false
	chooser.addFlags(GRANT_READ)
	activity.startActivity(chooser)
	return not _failed("opening the chooser", true)


## Whether the last call into Java threw (or gave nothing, `value` null); writes what to the journal.
static func _failed(what: String, value) -> bool:
	var thrown = JavaClassWrapper.get_exception()
	if thrown == null and value != null:
		return false
	Journal.warn("ui", "share: %s failed: %s" % [what, thrown.toString() if thrown != null else "nothing came"])
	return true
