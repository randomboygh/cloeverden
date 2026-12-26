extends RefCounted
## What the game hands to the phone's own «Поделиться»: a few words (text: a melody), a long text as
## a file (file: the debug windows' report, of which another app's message may keep the beginning
## alone), a picture (image: the photo mode's) and, in the Android app alone, a file that lies in the
## phone's shared storage (stored: a world given away). In a browser `navigator.share`, in the Android app
## the system chooser (Intent.ACTION_SEND through JavaClassWrapper). Elsewhere there is nothing to
## share with, so available() is false and a button for it stays hidden; but a browser without
## sharing (Xiaomi's own) saves a file, so its button is there under another name (takes_file).
## Callers: available() or takes_file() to show the button, the others on its tap.

const Journal := preload("res://src/shared/log/journal.gd")

const SEND := "android.intent.action.SEND"
const EXTRA_TEXT := "android.intent.extra.TEXT"
const EXTRA_STREAM := "android.intent.extra.STREAM"
## Intent.FLAG_GRANT_READ_URI_PERMISSION: the app picked may read the file shared.
const GRANT_READ := 1
## Where a text shared as a file lies on Android, the last one alone (lay_out): Godot's own
## FileProvider (`<package>.fileprovider`, all of user://) lends it to the app picked, and nothing of
## it is left in the phone's Downloads. It goes at a later start (Leftovers.PASSING).
const LENT := "user://shared"
## The page's part for a file: its bytes as base64 handed to navigator.share (a phone's browser; a
## tap's activation still holds when the game's frame calls it). 1 when it was asked for. With `keep`
## the page saves the file where the browser shares none; not when the player closed the sheet.
const PAGE_FILE := """(function (data, name, type, keep) {
	'use strict';
	var bin = atob(data);
	var bytes = new Uint8Array(bin.length);
	for (var i = 0; i < bin.length; i++) { bytes[i] = bin.charCodeAt(i); }
	var file = new File([bytes], name, {type: type});
	var save = function () {
		var link = document.createElement('a');
		link.href = URL.createObjectURL(file);
		link.download = name;
		link.style.display = 'none';
		document.body.appendChild(link);
		link.click();
		setTimeout(function () { URL.revokeObjectURL(link.href); link.remove(); }, 60000);
	};
	if (!navigator.canShare || !navigator.canShare({files: [file]})) {
		if (keep) { save(); }
		return keep ? 1 : 0;
	}
	navigator.share({files: [file]}).catch(function (e) {
		if (keep && e.name !== 'AbortError' && e.name !== 'InvalidStateError') { save(); }
	});
	return 1;
})(%s, %s, %s, %s);"""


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
	return available() and _choose("text/plain", EXTRA_TEXT, shared)


## Whether file() has where to put a file: this device's sharing, or a page, which saves what it cannot share.
static func takes_file() -> bool:
	return OS.has_feature("web") or available()


## Opens the sharing of `shared` as the text file `name` («….txt»: a browser shares few other kinds);
## whether it was asked for.
static func file(shared: String, name: String) -> bool:
	Journal.info("ui", "share: %s, %d bytes" % [name, shared.to_utf8_buffer().size()])
	if OS.has_feature("web"):
		return _page_file(shared.to_utf8_buffer(), name, "text/plain", true)
	if not available():
		return false
	var path := lay_out(shared, name)
	var uri: Variant = _lend(path) if path != "" else null
	return uri != null and _choose("text/plain", EXTRA_STREAM, uri)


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
		return _page_file(png, name, "image/png", false)
	return stored(uri, "image/png")


## Opens the sharing of the file of type `mime` at `uri` of the phone's shared storage (a Java Uri,
## AndroidFiles.to_downloads, to_pictures), in the Android app alone; whether it was asked for.
static func stored(uri: Variant, mime: String) -> bool:
	return not OS.has_feature("web") and available() and uri != null and _choose(mime, EXTRA_STREAM, uri)


## Writes `shared` as the file `name` in LENT, the one shared before gone; its path, "" when it
## could not be written.
static func lay_out(shared: String, name: String) -> String:
	DirAccess.make_dir_recursive_absolute(LENT)
	for before in DirAccess.get_files_at(LENT):
		DirAccess.remove_absolute(LENT.path_join(before))
	var path := LENT.path_join(name)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		Journal.warn("ui", "share: the file could not be written (%s)" % error_string(FileAccess.get_open_error()))
		return ""
	f.store_string(shared)
	f.close()
	return path


## Hands `bytes` to the page as the file `name` of type `mime` (PAGE_FILE); whether it was asked for.
static func _page_file(bytes: PackedByteArray, name: String, mime: String, keep: bool) -> bool:
	return int(JavaScriptBridge.eval(PAGE_FILE % [JSON.stringify(Marshalls.raw_to_base64(bytes)), JSON.stringify(name),
		JSON.stringify(mime), JSON.stringify(keep)], true)) == 1


## The address (a Java Uri) at which the app picked reads the file at `path` of user://, or null.
static func _lend(path: String) -> Variant:
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if _failed("the activity", activity):
		return null
	var lent = JavaClassWrapper.wrap("java.io.File").File(ProjectSettings.globalize_path(path))
	if _failed("the file", lent):
		return null
	var uri = JavaClassWrapper.wrap("androidx.core.content.FileProvider").getUriForFile(activity,
		activity.getPackageName() + ".fileprovider", lent)
	return null if _failed("the file's address", uri) else uri


## Opens Android's chooser of an app for `what`: words (`extra` EXTRA_TEXT) or the address of a file
## (EXTRA_STREAM, a Java Uri), of type `mime`. Whether it opened.
static func _choose(mime: String, extra: String, what: Variant) -> bool:
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if _failed("the activity", activity):
		return false
	var intent = JavaClassWrapper.wrap("android.content.Intent").call("Intent", SEND)
	if _failed("the sharing intent", intent):
		return false
	intent.setType(mime)
	intent.putExtra(extra, what)
	if _failed("what is shared", true):
		return false
	if extra == EXTRA_STREAM:
		# The clip and the flag go on to the chooser (createChooser), which shows the file's name.
		intent.setClipData(JavaClassWrapper.wrap("android.content.ClipData").newRawUri("", what))
		intent.addFlags(GRANT_READ)
		if _failed("the right to read it", true):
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
