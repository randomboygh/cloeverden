extends Node
## A newer build of the game and what it brings, for «Что нового» (the main menu's dot on the
## button, the update's changes on top of the page, «Обновить»), and the changes that came since
## the build run before this one.
##
## Every merge into main deploys the web build with `latest.json` beside it (tools/build_info.py
## --latest: the version, when its PR was merged, its newest changes) and publishes the same
## build as the GitHub release marked latest (APK, Windows, Linux). A build of main asks for that
## file once a run, WAIT s after the menu shows (the phone's cold start is not slowed); till the
## answer, or till there is none (offline), a throbber turns on the way to «Что нового» (`busy`).
## For a build of a pull request or the editor nothing is asked and nothing shows.
## A build is newer when its PR was merged later than this one's: the version's number is the
## PR's, which can go down when a smaller PR merges later.

const Journal := preload("res://src/shared/log/journal.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Playtest := preload("res://src/client/net/playtest.gd")

## The web build, always the newest of main (src/server/tunnel.gd PAGE).
const PAGE := "https://randomboygh.github.io/cloeverden/"
const LATEST := PAGE + "latest.json"
const RELEASES := "https://github.com/%s/releases/latest" % Playtest.REPO
## Where players bring ideas and questions («Ideas and feedback» of «What's new»): the repository's Discussions.
const DISCUSSIONS := "https://github.com/%s/discussions" % Playtest.REPO
## The builds this device ran: [run] merged and version of this one, of the one before.
const PATH := "user://versions.cfg"
## Seconds after the menu shows before asking, and how long the asking may take.
const WAIT := 3.0
const TIMEOUT := 15.0
## The web build's update: the game's pack and the page asked again past the browser's cache
## (Pages lets it keep them ten minutes), then the page reloaded with them.
const RELOAD_JS := "(function(){'use strict';var o={cache:'reload'};" \
		+ "Promise.all([fetch('index.pck',o),fetch(location.href,o)])" \
		+ ".catch(function(){}).then(function(){location.reload();});})();"

## The answer is here (`latest` holds the newer build, if there is one), or there is none.
signal answered

## The tests' own file (scene tests keep the player's).
static var path := PATH
## The newer build: {"version", "merged", "changes": [...]} as build_info.json, {} when none.
static var latest := {}
## When the PR of the build run before this one was merged, and its version; "" when none
## (the first run on this device).
static var before := ""
static var before_version := ""
## When the PR of the newest build whose changes the player has seen in «Что нового» was merged; "" when none.
static var seen := ""
## The newer build is on its way into the browser (`update`); the page starts anew once it is here.
static var loading := false
## The menu's node waiting for the answer. A menu gone before that (a world asked for at once) waits no more, and the
## next one asks again.
static var _asker: Node
static var _asked := false
static var _noted := false


## The build that runs: this one's build_info.json.
static func mine() -> Dictionary:
	return Protocol.build_info()


## When the PR of build `info` was merged (UTC, "2026-11-18T14:07:00Z"); "" when unknown (a
## run from the editor). Builds before this field take their newest change's.
static func merged_of(info: Dictionary) -> String:
	var m := str(info.get("merged", ""))
	if m == "":
		var changes: Variant = info.get("changes", [])
		if changes is Array and not changes.is_empty() and changes[0] is Dictionary:
			m = str(changes[0].get("merged", ""))
	return m


## Whether this build looks for a newer one: a build of main (not "dev", not a pull request's
## "+pr"), with a screen.
static func checks() -> bool:
	var v := Protocol.build_version()
	return not v.ends_with("dev") and not "+" in v and merged_of(mine()) != "" \
			and DisplayServer.get_name() != "headless"


## Remembers this run's build once a run; a build other than the one remembered moves that one
## to `before`, whose changes since are this build's new ones.
static func note_run(info := mine()) -> void:
	if _noted:
		return
	_noted = true
	var own := merged_of(info)
	if own == "":
		return
	var cfg := ConfigFile.new()
	cfg.load(path)
	seen = str(cfg.get_value("run", "seen", ""))
	var last := str(cfg.get_value("run", "merged", ""))
	if last == own:
		before = str(cfg.get_value("run", "before", ""))
		before_version = str(cfg.get_value("run", "before_version", ""))
		return
	before = last
	before_version = str(cfg.get_value("run", "version", ""))
	cfg.set_value("run", "merged", own)
	cfg.set_value("run", "version", str(info.get("version", "")))
	cfg.set_value("run", "before", before)
	cfg.set_value("run", "before_version", before_version)
	cfg.save(path)


## Forgets what was read of the file (Caches.forget_marks); the newer build found stays.
static func forget() -> void:
	_noted = false


## Whether change `c` of this build came since the build run before it.
static func is_new(c: Dictionary, info := mine()) -> bool:
	var m := str(c.get("merged", ""))
	return before != "" and m > before and m <= merged_of(info)


## A newer build is known.
static func newer() -> bool:
	return not latest.is_empty()


## Whether there is a newer build is being asked: from the menu's showing till the answer.
static func asking() -> bool:
	return is_instance_valid(_asker)


## What «Что нового» has to tell is being asked for, or the newer build loaded: the throbber on the way there.
static func busy() -> bool:
	return asking() or loading


## A newer build is known and the player has not opened «Что нового» since: the dot on the way there.
static func unseen() -> bool:
	return newer() and merged_of(latest) > seen


## «Что нового» is open: what the newer build brings is seen, kept on this device.
static func see() -> void:
	if not unseen():
		return
	seen = merged_of(latest)
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("run", "seen", seen)
	cfg.save(path)


## The changes the newer build brings, newest first ([] without one).
static func coming(info := mine()) -> Array:
	var own := merged_of(info)
	var out := []
	for c: Variant in latest.get("changes", []):
		if c is Dictionary and str(c.get("merged", "")) > own:
			out.append(c)
	return out


## Takes the newer build's file `data` (parsed latest.json): kept when its PR merged after this
## build's. Returns whether it is newer.
static func take(data: Variant, info := mine()) -> bool:
	if not data is Dictionary or not data.get("changes") is Array:
		return false
	var own := merged_of(info)
	if own == "" or merged_of(data) <= own:
		return false
	latest = data
	return true


## Gets the newer build: the web page reloaded, the APK or the PC archive of the latest
## release downloaded by the system's browser.
static func update() -> void:
	if OS.has_feature("web"):
		loading = true
		JavaScriptBridge.eval(RELOAD_JS, true)
		return
	var file := Protocol.game_name().to_lower().replace(" ", "-")
	if OS.has_feature("android"):
		OS.shell_open("%s/download/%s-android.apk" % [RELEASES, file])
	elif OS.has_feature("windows"):
		OS.shell_open("%s/download/%s-windows.zip" % [RELEASES, file])
	elif OS.has_feature("linuxbsd"):
		OS.shell_open("%s/download/%s-linux.tar.gz" % [RELEASES, file])
	else:
		OS.shell_open(RELEASES)


## Opens the players' talk (DISCUSSIONS) in the system's browser, on the web in a new tab.
static func open_feedback() -> void:
	OS.shell_open(DISCUSSIONS)


func _ready() -> void:
	note_run()
	if _asked or asking() or not checks():
		return
	_asker = self
	await get_tree().create_timer(WAIT).timeout
	var req := HTTPRequest.new()
	req.timeout = TIMEOUT
	# The browser already unpacks a gzip answer; the engine unpacking it again fails (stream_peer_gzip error in the log).
	req.accept_gzip = false
	# Not under the menu: it moves to Main behind it (Main.take_over), and a request taken out of the tree is dropped.
	get_tree().root.add_child(req)
	req.request_completed.connect(_on_answer)
	req.request_completed.connect(req.queue_free.unbind(4))
	# The time in the address: past any cache between here and Pages.
	if req.request("%s?t=%d" % [LATEST, int(Time.get_unix_time_from_system())]) != OK:
		req.queue_free()
		_end()


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		Journal.info("net", "updates: no answer from %s (result %d, code %d)" % [LATEST, result, code])
	elif take(JSON.parse_string(body.get_string_from_utf8())):
		Journal.info("net", "updates: a newer build %s" % latest.get("version", "?"))
	_end()


## What there is to know in this run is known.
func _end() -> void:
	_asker = null
	_asked = true
	answered.emit()
