extends Node
## Downloads Cloudflare's program `cloudflared` for the tunnel (Tunnel; 2п item 4, decision 227), once the host agreed to it
## (Config.tunnel_fetch): asks GitHub for the newest release of cloudflare/cloudflared, takes the file for this computer from
## it, checks its size and its SHA-256 against what GitHub tells of it, and puts it into `dir`. Nothing but that release's own
## address is asked, nothing half downloaded or changed on the way is ever run. Only on a computer with Windows or Linux
## (`asset`): on Android nothing is downloaded (Google Play's rules), for macOS Cloudflare has an archive only.

const RELEASE := "https://api.github.com/repos/cloudflare/cloudflared/releases/latest"
## What the address of the file must begin with, whatever the answer says.
const FILES := "https://github.com/cloudflare/cloudflared/releases/download/"
## The most bytes the answer and the program may have (56 MB in December 2026).
const ANSWER_MOST := 1 << 20
const PROGRAM_MOST := 200 << 20
## Seconds the answer may take, and the download may stand still.
const TIMEOUT := 20.0
const STALLED := 30.0

## It ended: the program's path, or "" and why not (plain English, for the log).
signal done(path: String, why: String)

## Where the program is kept.
static var dir := "user://cloudflared"
## Another place to ask, for the tests: the release's address and what its file's must begin with.
static var release := RELEASE
static var files := FILES

## Bytes of the program, 0 until GitHub told them.
var size := 0
var _http: HTTPRequest
var _sha := ""
var _part := ""
## How much had come when it was looked last, and when that changed (ms).
var _got := 0
var _moved := 0


## The name of the program's file in a release for this computer, "" when there is none.
static func asset() -> String:
	var arch: String = {"x86_64": "amd64", "x86_32": "386", "arm64": "arm64"}.get(Engine.get_architecture_name(), "")
	if arch == "" or not OS.has_feature("pc"):
		return ""
	if OS.has_feature("windows"):
		return "cloudflared-windows-%s.exe" % arch if arch != "arm64" else ""
	return "cloudflared-linux-" + arch if OS.has_feature("linux") else ""


## Where the downloaded program lies, there or not.
static func path() -> String:
	return ProjectSettings.globalize_path(dir.path_join("cloudflared.exe" if OS.has_feature("windows") else "cloudflared"))


## What a release's `answer` tells of the file `named`: {"url", "size", "sha"}, or {"why"} when it is not to be taken.
static func read(answer: Variant, named: String) -> Dictionary:
	if not answer is Dictionary or not answer.get("assets") is Array:
		return {"why": "GitHub's answer makes no sense"}
	for a: Variant in answer.assets:
		if not a is Dictionary or not a.get("name") is String or a.name != named:
			continue
		var url: Variant = a.get("browser_download_url")
		if not url is String or not url.begins_with(files) or url.contains(".."):
			return {"why": "the address of %s is not Cloudflare's" % named}
		var bytes: Variant = a.get("size")
		if not (bytes is float or bytes is int) or bytes <= 0 or bytes > PROGRAM_MOST:
			return {"why": "the size of %s makes no sense" % named}
		var digest: Variant = a.get("digest")
		if not digest is String or not digest.begins_with("sha256:") or digest.length() != 71 \
				or not digest.trim_prefix("sha256:").is_valid_hex_number():
			return {"why": "GitHub tells no checksum of %s" % named}
		return {"url": url, "size": int(bytes), "sha": digest.trim_prefix("sha256:").to_lower()}
	return {"why": "the release has no %s" % named}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	_http = HTTPRequest.new()
	_http.use_threads = true
	add_child(_http)
	_http.timeout = TIMEOUT
	_http.body_size_limit = ANSWER_MOST
	_http.request_completed.connect(_on_release, CONNECT_ONE_SHOT)
	if asset() == "":
		_end.call_deferred("", "Cloudflare has no cloudflared for this computer")
	elif _http.request(release, ["Accept: application/vnd.github+json"]) != OK:
		_end.call_deferred("", "GitHub cannot be asked")


## The share of it that has come, 0 to 1.
func share() -> float:
	return clampf(float(_got) / size, 0.0, 1.0) if size > 0 else 0.0


func _on_release(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_end("", "GitHub did not answer (%d, %d)" % [result, code])
		return
	var json := JSON.new()
	var told := read(json.data if json.parse(body.get_string_from_utf8()) == OK else null, asset())
	if told.has("why"):
		_end("", told.why)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	_sweep()
	size = told.size
	_sha = told.sha
	# Two servers may download at once: each into a file of its own.
	_part = "%s.%d.part" % [path(), OS.get_process_id()]
	_http.timeout = 0.0
	_http.body_size_limit = size
	_http.download_file = _part
	_http.request_completed.connect(_on_program, CONNECT_ONE_SHOT)
	_moved = Time.get_ticks_msec()
	if _http.request(told.url) != OK:
		_end("", "the download cannot be asked for")
		return
	set_process(true)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var got := _http.get_downloaded_bytes()
	if got != _got:
		_got = got
		_moved = now
	elif now - _moved > STALLED * 1000.0:
		_http.cancel_request()
		_end("", "the download stands still")


func _on_program(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	set_process(false)
	# The file is closed before it is read and moved.
	_http.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_end("", "the download broke off (%d, %d)" % [result, code])
	elif FileAccess.get_sha256(_part) != _sha:
		_end("", "what was downloaded is not what Cloudflare released (its checksum differs)")
	elif not OS.has_feature("windows") and FileAccess.set_unix_permissions(_part, 0x1C0) != OK:
		_end("", "the program cannot be made runnable")
	elif DirAccess.rename_absolute(_part, path()) != OK:
		_end("", "the program cannot be put into %s" % dir)
	else:
		_end(path(), "")


func _end(got: String, why: String) -> void:
	set_process(false)
	_drop_part()
	done.emit(got, why)


func _drop_part() -> void:
	if _part != "" and FileAccess.file_exists(_part):
		DirAccess.remove_absolute(_part)


## Takes away what downloads cut short long ago left (the game killed in the middle of one).
static func _sweep() -> void:
	for f in DirAccess.get_files_at(dir):
		var old := dir.path_join(f)
		if f.ends_with(".part") and Time.get_unix_time_from_system() - FileAccess.get_modified_time(old) > 3600.0:
			DirAccess.remove_absolute(old)


func _exit_tree() -> void:
	_http.cancel_request()
	_drop_part()
