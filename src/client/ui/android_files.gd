extends RefCounted
## Files of the phone's shared storage through Android's own classes (JavaClassWrapper and the
## AndroidRuntime plugin of Godot), for what Godot 4.5.1's system file dialogs cannot do there.
## Its Android file picker hands the game a path made from the address of the file chosen
## (FilePicker.kt → MediaStoreData.getFilePathFromUri) and none at all for another app's file
## picked through the Downloads or Recent, a file its save dialog makes is deleted again at once,
## and the game may neither write such a path (Android 10, a memory card) nor read another app's
## file there (Android 11 and later). So a file the game hands out goes into the shared Downloads
## through MediaStore (no dialog, no permission), and to read one the player picks the game opens
## the system's picker itself (open_picker) and takes its answer, the file's address with the
## right to read it, from the activity's result registry (picker_answer, copy_uri): any file
## anywhere, another app's, a memory card's, a cloud's. Where that cannot be set up, Godot's own
## picker is read by the address rebuilt from its path (copy_picked).
##
## Every call into Java is checked (JavaClassWrapper.get_exception) and what failed is written to
## the journal; nothing here runs off Android.

const Journal := preload("res://src/shared/log/journal.gd")

## The provider of the phone's storage and memory cards as the system's file dialogs show them.
const STORAGE := "com.android.externalstorage.documents"
## Android 10 (API 29): MediaStore.Downloads, its RELATIVE_PATH, FileUtils.copy, Godot's picker.
const SDK_MIN := 29
## The type of the files handed out.
const MIME := "application/zip"
## The picker the game opens: Intent.ACTION_OPEN_DOCUMENT, its category of files that can be
## opened, DocumentsContract.EXTRA_INITIAL_URI (where it opens), Activity.RESULT_OK.
const OPEN_DOCUMENT := "android.intent.action.OPEN_DOCUMENT"
const OPENABLE := "android.intent.category.OPENABLE"
const INITIAL_URI := "android.provider.extra.INITIAL_URI"
const RESULT_OK := -1
## The game's own key and request code in the activity's result registry (androidx.activity
## 1.8.1 in Godot 4.5.1's template): the registry keeps an answer that comes for a request code
## of one of its keys with no callback as a pending result, which its saved state shows. The
## names of the registry's saved state (ActivityResultRegistry's KEY_COMPONENT_ACTIVITY_*).
const PICK_KEY := "cloeverden.files.pick"
const PICK_CODE := 0x2C1E0F11
const SAVED_CODES := "KEY_COMPONENT_ACTIVITY_REGISTERED_RCS"
const SAVED_KEYS := "KEY_COMPONENT_ACTIVITY_REGISTERED_KEYS"
const SAVED_ANSWERS := "KEY_COMPONENT_ACTIVITY_PENDING_RESULT"

## The registry's answer for PICK_KEY when the picker was opened (System.identityHashCode, 0 for
## none): one that differs is the picker's.
static var _answer_before := 0


## Whether this is an Android of SDK_MIN or later (taken as one when the version cannot be
## read) with Godot's runtime plugin.
static func usable() -> bool:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return false
	var version = JavaClassWrapper.wrap("android.os.Build$VERSION")
	var sdk = version.get("SDK_INT") if version != null else null
	return not (sdk is int) or sdk >= SDK_MIN


## The folder `folder` of the shared Downloads as a path (where the picker opens); "" where
## there is none.
static func downloads(folder: String) -> String:
	var root := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	return root.path_join(folder) if root != "" else ""


## Copies file `from` (user:// or another path of the game's own) into the shared Downloads,
## folder `folder`, as `name`, through MediaStore; its address (a Java Uri, to share it, Share.stored), null when
## not all of it was written.
static func to_downloads(from: String, folder: String, name: String) -> Variant:
	return _to_shared(from, "android.provider.MediaStore$Downloads", "Download/%s/" % folder, name, MIME)


## Copies picture `from` (a PNG of the game's own, the photo mode's) into the phone's shared
## Pictures, folder `folder`, as `name`, through MediaStore, where the gallery shows it; its address
## (a Java Uri, to share it, Share.image), null when not all of it was written.
static func to_pictures(from: String, folder: String, name: String) -> Variant:
	return _to_shared(from, "android.provider.MediaStore$Images$Media", "Pictures/%s/" % folder, name, "image/png")


## Copies file `from` into MediaStore collection `collection` (a class with getContentUri),
## at `relative` (a RELATIVE_PATH), as `name` of type `mime`; the new file's address (a Java Uri),
## null when not all of it was written.
static func _to_shared(from: String, collection: String, relative: String, name: String, mime: String) -> Variant:
	var resolver = _resolver()
	if resolver == null:
		return null
	var values = JavaClassWrapper.wrap("android.content.ContentValues").ContentValues()
	values.put("_display_name", name)
	values.put("mime_type", mime)
	values.put("relative_path", relative)
	var place = JavaClassWrapper.wrap(collection).getContentUri("external")
	if _failed("the shared collection", place):
		return null
	var uri = resolver.insert(place, values)
	if _failed("a new shared file", uri):
		return null
	var output = resolver.openOutputStream(uri)
	if _failed("writing the new file", output):
		return null
	return uri if _copy(from, output, true) else null


## Copies the file the system's picker chose, which Godot gave as the path `path` of the shared
## storage, to `to` (user:// or another path of the game's own), reading it by its address in
## the storage provider: on the phone's own storage first, then on the memory card the path is
## named after (Godot names a card's file after the shared storage's root whatever card it lies
## on). Whether all of it was copied.
static func copy_picked(path: String, to: String) -> bool:
	var resolver = _resolver()
	if resolver == null:
		return false
	var root_dir = JavaClassWrapper.wrap("android.os.Environment").getExternalStorageDirectory()
	if _failed("the shared storage", root_dir):
		return false
	var root: String = root_dir.getAbsolutePath()
	if not path.begins_with(root + "/"):
		Journal.warn("save", "android files: %s is not in %s" % [path, root], true)
		return false
	var inside := path.trim_prefix(root + "/")
	var volumes := ["primary"]
	if root.get_base_dir() == "/storage":
		volumes.append(root.get_file())
	var contract = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	for volume: String in volumes:
		var uri = contract.buildDocumentUri(STORAGE, "%s:%s" % [volume, inside])
		if _failed("the address of the file picked", uri):
			return false
		var input = resolver.openInputStream(uri)
		if _failed("reading %s:%s" % [volume, inside], input, true):
			continue
		var output = JavaClassWrapper.wrap("java.io.FileOutputStream").FileOutputStream(ProjectSettings.globalize_path(to))
		if _failed("writing " + to, output):
			input.close()
			return false
		return _copy_streams(input, output)
	return false


## The storage provider's id of the document at path `path` of the shared storage or a memory
## card ("primary:Download/Cloeverden", "5205-FE93:Download"); "" for another path.
static func document_id(path: String) -> String:
	var parts := path.trim_prefix("/").trim_suffix("/").split("/")
	if parts.size() < 2 or parts[0] != "storage":
		return ""
	if parts[1] == "emulated" or parts[1] == "self":
		return "primary:" + "/".join(parts.slice(3)) if parts.size() >= 3 else ""
	return parts[1] + ":" + "/".join(parts.slice(2))


## Opens the system's document picker for one file of any kind, at the folder `folder` of the
## shared storage when it is there, on the game's own request code (bound once to PICK_KEY in the
## activity's result registry: its saved state with that pair added, restored); whether it
## opened. Its answer then waits in the registry (picker_answer).
static func open_picker(folder: String) -> bool:
	if not usable():
		return false
	var activity = _activity()
	if activity == null:
		return false
	var registry = activity.getActivityResultRegistry()
	if _failed("the activity's result registry", registry) or not _bind(registry):
		return false
	_answer_before = _answer_id(_answer(registry))
	var intent = JavaClassWrapper.wrap("android.content.Intent").call("Intent", OPEN_DOCUMENT)
	if _failed("the picker's intent", intent):
		return false
	intent.addCategory(OPENABLE)
	intent.setType("*/*")
	var id := document_id(folder)
	if id != "" and DirAccess.dir_exists_absolute(folder):
		var start = JavaClassWrapper.wrap("android.provider.DocumentsContract").buildDocumentUri(STORAGE, id)
		if not _failed("the picker's folder", start):
			intent.putExtra(INITIAL_URI, start)
	if _failed("the picker's settings", true):
		return false
	activity.startActivityForResult(intent, PICK_CODE)
	if _failed("opening the picker", true):
		return false
	Journal.info("save", "android files: the picker opened")
	return true


## What the picker open_picker opened answered: {} while it has not, else {"uri": the content
## address of the file picked, "" when none was}.
static func picker_answer() -> Dictionary:
	var activity = _activity() if usable() else null
	if activity == null:
		return {}
	var registry = activity.getActivityResultRegistry()
	if _failed("the activity's result registry", registry):
		return {}
	var answer = _answer(registry)
	var id := _answer_id(answer)
	if id == 0 or id == _answer_before:
		return {}
	_answer_before = id
	if answer.getResultCode() != RESULT_OK:
		return {"uri": ""}
	var data = answer.getData()
	var uri = data.getData() if data != null else null
	if _failed("the file picked", uri):
		return {"uri": ""}
	return {"uri": String(uri.toString())}


## Copies the file at content address `address` to `to` (user:// or another path of the game's
## own); whether all of it was copied.
static func copy_uri(address: String, to: String) -> bool:
	var resolver = _resolver()
	if resolver == null:
		return false
	var uri = JavaClassWrapper.wrap("android.net.Uri").parse(address)
	if _failed("the address " + address, uri, true):
		return false
	var input = resolver.openInputStream(uri)
	if _failed("reading " + address, input, true):
		return false
	var output = JavaClassWrapper.wrap("java.io.FileOutputStream").FileOutputStream(ProjectSettings.globalize_path(to))
	if _failed("writing " + to, output):
		input.close()
		return false
	return _copy_streams(input, output)


## The game's activity; null off Android.
static func _activity():
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	return null if _failed("the activity", activity) else activity


## Binds PICK_CODE to PICK_KEY in the activity's result registry `registry` unless it is so
## already: its state saved, the pair added to the saved lists, the state restored (which binds
## every saved pair anew, androidx.activity 1.8.1). Whether the pair is bound.
static func _bind(registry) -> bool:
	var saved = _saved(registry)
	if saved == null:
		return false
	var codes = saved.getIntegerArrayList(SAVED_CODES)
	var keys = saved.getStringArrayList(SAVED_KEYS)
	if _failed("the registry's request codes", codes) or _failed("the registry's keys", keys):
		return false
	var key = JavaClassWrapper.wrap("java.lang.String").call("String", PICK_KEY)
	var code = JavaClassWrapper.wrap("java.lang.Integer").call("Integer", PICK_CODE)
	if _failed("the picker's key", key) or _failed("the picker's request code", code):
		return false
	if keys.contains(key):
		return true
	if codes.contains(code):
		Journal.warn("save", "android files: request code %d is taken in the result registry" % PICK_CODE)
		return false
	codes.add(code)
	keys.add(key)
	registry.onRestoreInstanceState(saved)
	return not _failed("binding the picker's request code", true)


## The state of the activity's result registry `registry` as it would save it (a Bundle); null
## when it cannot be had.
static func _saved(registry):
	var saved = JavaClassWrapper.wrap("android.os.Bundle").call("Bundle")
	if _failed("a bundle", saved):
		return null
	registry.onSaveInstanceState(saved)
	return null if _failed("the registry's state", true) else saved


## The answer the registry `registry` keeps for PICK_KEY (an ActivityResult); null for none.
static func _answer(registry):
	var saved = _saved(registry)
	var answers = saved.getBundle(SAVED_ANSWERS) if saved != null else null
	if answers == null or JavaClassWrapper.get_exception() != null:
		return null
	var answer = answers.getParcelable(PICK_KEY)
	return null if JavaClassWrapper.get_exception() != null else answer


## Which answer `answer` is (System.identityHashCode); 0 for none.
static func _answer_id(answer) -> int:
	if answer == null:
		return 0
	var id = JavaClassWrapper.wrap("java.lang.System").identityHashCode(answer)
	return 0 if _failed("the answer's identity", id) else int(id)


## The content resolver of the app; null off Android.
static func _resolver():
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	var context = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if _failed("the app's context", context):
		return null
	var resolver = context.getContentResolver()
	return null if _failed("the content resolver", resolver) else resolver


## Copies file `from` of the game's own into the Java stream `output` and closes both.
static func _copy(from: String, output, detail := false) -> bool:
	var input = JavaClassWrapper.wrap("java.io.FileInputStream").FileInputStream(ProjectSettings.globalize_path(from))
	if _failed("reading " + from, input, detail):
		output.close()
		return false
	return _copy_streams(input, output)


## Copies the Java stream `input` into `output` (FileUtils.copy) and closes both; whether all
## of it went (closing the output writes its last bytes).
static func _copy_streams(input, output) -> bool:
	var moved = JavaClassWrapper.wrap("android.os.FileUtils").copy(input, output)
	var ok := not _failed("copying", moved)
	input.close()
	output.close()
	return not _failed("closing the copy", true) and ok


## Whether the last call into Java threw (or gave nothing, `value` null); writes what to the
## journal.
static func _failed(what: String, value, detail := false) -> bool:
	var thrown = JavaClassWrapper.get_exception()
	if thrown == null and value != null:
		return false
	var why: String = thrown.toString() if thrown != null else "nothing came"
	Journal.warn("save", "android files: %s failed: %s" % [what, why], detail)
	return true
