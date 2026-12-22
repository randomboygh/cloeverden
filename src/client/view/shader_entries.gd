extends RefCounted
## On a PC (the Compatibility renderer, whose programs the engine keeps on the disk) the engine, before it first draws
## with a shader it has no file of, builds four programs of it for a mix of lights the game never has
## (ShaderGLES3::_initialize_version: the default specialization, with a sky's radiance map and no base pass), and only
## then the ones it draws with. On the first start after an update those were 112 of the warm-up's 152 programs and two
## thirds of its time, four of a shader in one call, so no order of the kinds helped: the trees' alone stood a GTX 1650's
## window for 14 s, and Windows takes a window for hung after 5 (2026-12-22; the browser has stubs for them,
## tools/web_patch.py STUBS).
##
## A file that holds no program makes the engine skip them: it then builds each program as it is first drawn with, and
## writes them all into the file itself. So before anything is drawn the game lays such an entry, 28 bytes, for each of
## its shaders the engine has no file of (lay). A file's name is a hash of the GLSL the engine makes of the shader, which
## a script cannot ask for: tools/shader_names.gd draws the game's shaders once when the PC builds are made and writes
## the names down (NAMES). A name that fits nothing (another engine's, a shader changed since, a PC without OpenGL that
## draws through ANGLE) costs nothing: the engine then builds as it always did.

const Journal := preload("res://src/shared/log/journal.gd")

## The engine's files of the 3D shaders' programs, a folder for each graphics driver met (hashed with its version).
const CACHE := "user://shader_cache/SceneShaderGLES3"
## The files' names without the ending, one a line, after a line of the format's version and how many variants a file
## holds. Not in git; in the PC builds only.
const NAMES := "res://shader_names.txt"
const ENDING := ".cache"
## What a file starts with (ShaderGLES3's shader_file_header).
const MAGIC := "GLSC"

## How many entries this start laid, and the files there were before, by path (told).
static var laid := 0
static var _before := {}


## Lays the entries the engine has no file for; before the first 3D thing is drawn.
static func lay() -> void:
	laid = 0
	_before = {}
	var list := listed()
	if list.is_empty() or DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(CACHE) \
			or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	for driver in DirAccess.get_directories_at(CACHE):
		var dir := CACHE.path_join(driver)
		for file in DirAccess.get_files_at(dir):
			_before[dir.path_join(file)] = true
		# Which of the folders is this driver's is not known: an entry in another's is never read.
		laid = maxi(laid, lay_in(dir, list))
	if laid > 0:
		Journal.info("view", "shaders to build anew: %d empty entries laid for the engine" % laid)


## The list of NAMES: {version, variants, names}, {} without one (the game run from its sources, the browser, a phone).
static func listed() -> Dictionary:
	if not FileAccess.file_exists(NAMES):
		return {}
	return read(FileAccess.get_file_as_string(NAMES))


static func read(text: String) -> Dictionary:
	var lines := text.split("\n", false)
	var head := lines[0].split_floats(" ") if not lines.is_empty() else PackedFloat64Array()
	if head.size() != 2:
		return {}
	return {"version": int(head[0]), "variants": int(head[1]), "names": lines.slice(1)}


## A file of the engine's that holds no program: `variants` empty lists of them.
static func entry(version: int, variants: int) -> PackedByteArray:
	var bytes := MAGIC.to_ascii_buffer()
	bytes.resize(12 + 4 * variants)
	bytes.encode_u32(4, version)
	bytes.encode_u32(8, variants)
	return bytes


## Lays the entries of `list` that `dir` has no file for; how many.
static func lay_in(dir: String, list: Dictionary) -> int:
	var empty := entry(list.version, list.variants)
	var n := 0
	for name: String in list.names:
		var path := dir.path_join(name + ENDING)
		if FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			# A full disk or a folder one may not write to: the engine builds as it always did.
			return n
		f.store_buffer(empty)
		f.close()
		n += 1
	return n


## For the warm-up's line in the report, how it went: how many of the entries laid the engine wrote programs into, and
## how many files of shaders not listed it made ("" with neither).
static func told() -> String:
	var list := listed()
	if list.is_empty() or not DirAccess.dir_exists_absolute(CACHE):
		return ""
	var size := entry(list.version, list.variants).size()
	var taken := 0
	var unknown := 0
	for driver in DirAccess.get_directories_at(CACHE):
		var dir := CACHE.path_join(driver)
		for file in DirAccess.get_files_at(dir):
			var path := dir.path_join(file)
			if _before.has(path):
				continue
			if not list.names.has(file.trim_suffix(ENDING)):
				unknown += 1
			elif FileAccess.get_size(path) > size:
				taken += 1
	if laid == 0 and unknown == 0:
		return ""
	return "entries laid %d, built into %d, shaders not listed %d" % [laid, taken, unknown]
