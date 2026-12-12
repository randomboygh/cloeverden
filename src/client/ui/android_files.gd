extends RefCounted
## Files of the phone's shared storage through Android's own classes (JavaClassWrapper and the
## AndroidRuntime plugin of Godot), for what Godot 4.5.1's system file dialogs cannot do there.
## Its Android file picker hands the game a path made from the address of the file chosen
## (FilePicker.kt → MediaStoreData.getFilePathFromUri), a file its save dialog makes is deleted
## again at once, and the game may neither write such a path (Android 10, a memory card) nor read
## another app's file there (Android 11 and later: the saves' file of the game's app of its former
## name). So a file the game hands out goes into the shared Downloads through MediaStore (no
## dialog, no permission), and a file the player picked is read by its address in the system's
## storage provider, rebuilt from that path: the picker's grant covers that address (a pick made
## through the Downloads or Recent comes back with no path at all). Between two apps of the game
## on one phone a file is lent instead: one app lets the other read it from its own FileProvider
## (lend, served, copy_uri).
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
## folder `folder`, as `name`, through MediaStore; whether all of it was written.
static func to_downloads(from: String, folder: String, name: String) -> bool:
	var resolver = _resolver()
	if resolver == null:
		return false
	var values = JavaClassWrapper.wrap("android.content.ContentValues").ContentValues()
	values.put("_display_name", name)
	values.put("mime_type", MIME)
	values.put("relative_path", "Download/%s/" % folder)
	var place = JavaClassWrapper.wrap("android.provider.MediaStore$Downloads").getContentUri("external")
	if _failed("the Downloads collection", place):
		return false
	var uri = resolver.insert(place, values)
	if _failed("a new file in the Downloads", uri):
		return false
	var output = resolver.openOutputStream(uri)
	if _failed("writing the new file", output):
		return false
	return _copy(from, output, true)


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


## The app's id (its package, "io.github.randomboygh.cloeverden"); "" off Android.
static func app_id() -> String:
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var context = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if _failed("the app's context", context):
		return ""
	var id = context.getPackageName()
	return "" if _failed("the app's id", id) else String(id)


## The address at which app `app`'s own FileProvider (Godot's, `<app>.fileprovider`) serves file
## `name` of its files' folder (user://): the root "filesRoot" of godot_provider_paths.xml.
static func served(app: String, name: String) -> String:
	return "content://%s.fileprovider/filesRoot/%s" % [app, name.uri_encode()]


## Lets app `to_app` read file `name` of this app's files' folder (user://) through this app's
## FileProvider (Context.grantUriPermission, kept until the phone starts again or it is granted
## anew): no storage, no dialog, the other app reads it by served(). Whether it was granted.
static func lend(name: String, to_app: String) -> bool:
	var me := app_id()
	if me == "":
		return false
	var context = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var address := served(me, name)
	var uri = JavaClassWrapper.wrap("android.net.Uri").parse(address)
	if _failed("the address " + address, uri):
		return false
	context.grantUriPermission(to_app, uri, 1) # Intent.FLAG_GRANT_READ_URI_PERMISSION
	if _failed("letting %s read %s" % [to_app, address], true):
		return false
	Journal.info("save", "android files: %s may read %s" % [to_app, address])
	return true


## Whether the file at content address `address` can be read (opened and closed again); says
## nothing to the journal when it cannot (another app not there, nothing lent).
static func readable(address: String) -> bool:
	var resolver = _resolver()
	if resolver == null:
		return false
	var uri = JavaClassWrapper.wrap("android.net.Uri").parse(address)
	if uri == null or JavaClassWrapper.get_exception() != null:
		return false
	var input = resolver.openInputStream(uri)
	var thrown = JavaClassWrapper.get_exception()
	if thrown != null or input == null:
		Journal.debug("save", "android files: %s cannot be read: %s" % [address, thrown.toString() if thrown != null else "nothing came"])
		return false
	input.close()
	return true


## Copies the file at content address `address` to `to` (user:// or another path of the game's
## own); whether all of it was copied.
static func copy_uri(address: String, to: String) -> bool:
	var resolver = _resolver()
	if resolver == null:
		return false
	var uri = JavaClassWrapper.wrap("android.net.Uri").parse(address)
	if _failed("the address " + address, uri):
		return false
	var input = resolver.openInputStream(uri)
	if _failed("reading " + address, input):
		return false
	var output = JavaClassWrapper.wrap("java.io.FileOutputStream").FileOutputStream(ProjectSettings.globalize_path(to))
	if _failed("writing " + to, output):
		input.close()
		return false
	return _copy_streams(input, output)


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
