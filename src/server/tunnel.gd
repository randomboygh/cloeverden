extends RefCounted
## Access from the internet (plan/architecture/server.md, «Доступ из интернета», decision
## 153 6Б): runs Cloudflare's `cloudflared tunnel --url http://localhost:<port>` beside
## the server and reads the address it gives (`https://<words>.trycloudflare.com`) from
## what it prints; friends join `wss://<words>.trycloudflare.com`, or open the game's page
## with `?server=` and that address (`link`). No account and no router setup: a quick
## tunnel gets a new address each start. `cloudflared` is looked for where it was told
## (Config.cloudflared), beside the game's executable, where the game downloads it, then on the PATH; without it
## it is downloaded when the host agreed (`fetches`, TunnelFetch), else `state` is MISSING. A tunnel that ends, gives no
## address or is not known to Cloudflare any more (`refused`: a computer that slept) is raised again after WAITS, with
## another address. Only on a computer (OS.execute_with_pipe).

const TunnelFetch := preload("res://src/server/tunnel_fetch.gd")

## Where the web build lives; a friend's link opens it with the server's address.
const PAGE := "https://randomboygh.github.io/cloeverden/"
## Bytes read from cloudflared's output a poll at most, and kept to look for the address.
const READ := 4096
const KEPT := 16384
## How it stands (`state`), words as they go to the game through the door (HostDoor).
const OFF := "off"
const MISSING := "missing"
const FETCHING := "fetching"
const STARTING := "starting"
const UP := "up"
const AGAIN := "again"
## Seconds before it is raised again, after each fall in a row; one that was up for STEADY begins anew.
const WAITS := [3.0, 10.0, 30.0, 60.0, 120.0, 300.0]
const STEADY := 60.0
## Seconds it may take to give an address, and to be refused by Cloudflare, before it is raised anew.
const ADDRESS_WITHIN := 60.0
const REFUSED_FOR := 30.0
## An address is printed a moment before the connection to it is there: it is given out once that is, or after so many seconds.
const CONNECTED_WITHIN := 10.0
const CONNECTED := "Registered tunnel connection"
## Seconds between two looks whether the process is there.
const LOOK_EVERY := 0.5
## A program the game downloaded is downloaded anew when it is this old, days: Cloudflare supports a version for a year.
const OLD_DAYS := 180

var state := OFF
## The address found ("" until cloudflared gives it): wss://….trycloudflare.com.
var url := ""
## How many addresses it gave: from the second on those who had the one before need the new one.
var links := 0
## Why the tunnel is not there, "" while it runs or starts (plain English, for the log).
var failed := ""
## The host agreed that the program is downloaded, and the node its download goes under.
var fetches := false
var host: Node
## The program run, and its process.
var program := ""
var pid := 0
var _pipes := {}
var _text := ""
var _port := 0
var _told := ""
var _fetch: TunnelFetch
var _renewed := false
var _falls := 0
## Seconds (Time.get_ticks_msec) since this one was started, printed its address and was refused (-1 for not), of the next look and the next start.
var _since := 0.0
var _seen := -1.0
var _refused := -1.0
var _look := 0.0
var _at := 0.0


## Starts cloudflared for the server's `port`, the program at `path` ("" to look for
## it), downloading it first when it is not here and `fetches`; false (and `failed` says why) when it cannot.
func start(port: int, path := "") -> bool:
	_port = port
	_told = path
	return _begin()


func _begin() -> bool:
	failed = ""
	program = find(_told)
	var can_fetch := fetches and host != null and _told == "" and TunnelFetch.asset() != ""
	if can_fetch and (program == "" or not _renewed and _old(program)):
		_renewed = true
		state = FETCHING
		_fetch = TunnelFetch.new()
		_fetch.done.connect(_on_fetched)
		host.add_child(_fetch)
		return true
	if program == "":
		state = MISSING
		failed = "cloudflared not found: download it from github.com/cloudflare/cloudflared/releases and put it beside the game"
		return false
	return _run()


func _run() -> bool:
	var args := PackedStringArray(["tunnel", "--no-autoupdate", "--url", "http://localhost:%d" % _port])
	_text = ""
	_refused = -1.0
	_seen = -1.0
	_since = _now()
	_pipes = OS.execute_with_pipe(program, args, false)
	if _pipes.is_empty():
		_fall("cloudflared did not start: " + program)
		return false
	pid = int(_pipes.pid)
	state = STARTING
	return true


func _on_fetched(got: String, why: String) -> void:
	_drop_fetch()
	if got == "" and program == "":
		_fall("cloudflared was not downloaded: " + why)
		return
	# One of before is good enough when a newer one did not come.
	program = got if got != "" else program
	_run()


## The share of the program downloaded, 0 to 1.
func share() -> float:
	return _fetch.share() if _fetch != null else 0.0


## Seconds till it is raised again (AGAIN), 0 otherwise.
func wait() -> int:
	return maxi(1, ceili(_at - _now())) if state == AGAIN else 0


## Reads what cloudflared printed since the last poll and raises it again when it is time; true when the address was found
## just now.
func poll() -> bool:
	var now := _now()
	if state == AGAIN and now >= _at:
		_begin()
	if state not in [STARTING, UP]:
		return false
	for k in ["stderr", "stdio"]:
		var f: FileAccess = _pipes.get(k)
		if f == null:
			continue
		var got := f.get_buffer(READ)
		if not got.is_empty():
			_text = (_text + got.get_string_from_utf8()).right(KEPT)
	var found := ""
	if url == "":
		found = url_in(_text)
		if found != "" and _seen < 0.0:
			_seen = now
		if found != "" and not _text.contains(CONNECTED) and now - _seen < CONNECTED_WITHIN:
			found = ""
	if found != "":
		url = found
		links += 1
		state = UP
	if now >= _look:
		_look = now + LOOK_EVERY
		if refused(_text):
			_refused = now if _refused < 0.0 else _refused
		else:
			_refused = -1.0
		if not OS.is_process_running(pid):
			_fall("cloudflared stopped" if url != "" else "cloudflared stopped without giving an address")
		elif url == "" and now - _since > ADDRESS_WITHIN:
			_fall("cloudflared gave no address")
		elif _refused >= 0.0 and now - _refused > REFUSED_FOR:
			_fall("Cloudflare does not know the tunnel any more")
	return found != "" and state == UP


## The tunnel is no more, `why`: it is raised again after a while.
func _fall(why: String) -> void:
	if url != "" and _now() - _since > STEADY:
		_falls = 0
	_kill()
	url = ""
	failed = why
	state = AGAIN
	_at = _now() + WAITS[mini(_falls, WAITS.size() - 1)]
	_falls += 1


## Stops cloudflared, or its download.
func stop() -> void:
	_drop_fetch()
	_kill()
	state = OFF


func _kill() -> void:
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	pid = 0
	_pipes = {}


func _drop_fetch() -> void:
	if _fetch != null:
		_fetch.queue_free()
		_fetch = null


## The page of the game that opens «Присоединиться» with this server's address.
func link() -> String:
	return PAGE + "?server=" + url if url != "" else ""


## How it stands, for the game's window (HostDoor).
func told() -> Dictionary:
	return {"state": state, "url": url, "link": link(), "links": links, "share": share(), "wait": wait()}


## The quick tunnel's address in cloudflared's output `text`, as wss://, "" when none.
static func url_in(text: String) -> String:
	var re := RegEx.create_from_string("https://([a-z0-9-]+\\.trycloudflare\\.com)")
	for m in re.search_all(text):
		# Where it asks for a tunnel, as an error of it names it.
		if m.get_string(1) != "api.trycloudflare.com":
			return "wss://" + m.get_string(1)
	return ""


## Whether the last that cloudflared's output `text` says of its connection is that Cloudflare refuses it.
static func refused(text: String) -> bool:
	return text.rfind("Unauthorized:") > text.rfind(CONNECTED)


## The cloudflared to run: `path` when it is a file, else one beside the game's
## executable, else the one downloaded (TunnelFetch), else the name for the PATH (when `which`/`where` finds it); "" for none.
static func find(path := "") -> String:
	if path != "":
		# On Android the path is that of a library of the APK, which FileAccess does not see (KeepServer.cloudflared).
		return path if OS.has_feature("android") or FileAccess.file_exists(path) else ""
	var exe := "cloudflared.exe" if OS.has_feature("windows") else "cloudflared"
	var beside := OS.get_executable_path().get_base_dir().path_join(exe)
	for here: String in [beside, TunnelFetch.path()]:
		if FileAccess.file_exists(here):
			return here
	var out: Array = []
	if OS.execute("where" if OS.has_feature("windows") else "which", [exe], out) == 0 and not out.is_empty():
		var first := str(out[0]).strip_edges().get_slice("\n", 0).strip_edges()
		if first != "":
			return first
	return ""


## Whether `path` was downloaded by the game so long ago that a newer one is wanted.
static func _old(path: String) -> bool:
	return path == TunnelFetch.path() and Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) > OLD_DAYS * 86400.0


## Whether the host must be asked before the tunnel can be: cloudflared (`path` as Config.cloudflared) is not here, but there
## is one to download.
static func must_ask(path := "") -> bool:
	return path == "" and TunnelFetch.asset() != "" and find() == ""


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
