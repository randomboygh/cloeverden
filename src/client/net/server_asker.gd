extends RefCounted
## What servers tell of themselves before the player joins one (Protocol.ABOUT, ServerFacts), for
## «Присоединиться»: a short connection to each address asked, closed once the answer came. A server of before
## the question closes it with «hello first» (OLD): what it plays by is seen only from the inside. Only what the
## player typed, picked or joined before is asked; an address being typed waits till it stands still (typed). The
## servers of the home network tell the same by themselves (LanFinder).

const Protocol := preload("res://src/shared/net/protocol.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## How an address stands: not asked, asked and not heard yet, answered, a server of a version of before the
## question, nobody there.
enum { NONE, ASKING, TOLD, OLD, SILENT }

## Seconds an address has to answer; seconds before it is asked again; seconds one typed stands unchanged first.
const WAIT := 8.0
const AGAIN := 15.0
const STILL := 0.7
## Connections open at once at most: the others wait for their turn.
const AT_ONCE := 4
## Bytes a connection holds each way (an answer has about 400), and an answer read at most.
const BUFFER := 16 << 10
const ANSWER_MOST := 4 << 10


## An address asked: its connection (null between questions), when it began and ended, and what came of it.
class Ask extends RefCounted:
	var ws: WebSocketPeer
	var waiting := false
	var sent := false
	var since := 0.0
	var ended := -INF
	var state := NONE
	var facts := {}


## The page is served over https: a browser opens only `wss://` from it (ServerList.problem).
var secure := false
var _asks := {}
var _typed := ""
var _typed_at := 0.0


## Whether `url` (ServerList.normalize) is a whole address worth asking: one half typed (`192.168.1`) is not.
func may_ask(url: String) -> bool:
	if ServerList.problem(url, secure) != "":
		return false
	var host := url.get_slice("://", 1).get_slice("/", 0)
	if host.begins_with("["):
		return host.contains("]")
	host = host.get_slice(":", 0)
	if host.replace(".", "").is_valid_int():
		return host.is_valid_ip_address()
	return host == "localhost" or host.get_slice_count(".") > 1 and host.get_slice(".", host.get_slice_count(".") - 1).length() > 1


## Asks the server of `url` what it is, unless it is being asked or was within AGAIN seconds; `now` in seconds.
func ask(url: String, now: float) -> void:
	if not may_ask(url):
		return
	var a: Ask = _asks.get(url)
	if a == null:
		a = Ask.new()
		_asks[url] = a
	if a.ws != null or a.waiting or now - a.ended < AGAIN:
		return
	a.waiting = true
	if a.state != TOLD:
		a.state = ASKING


## The address in the field is `url` now: it is asked once it stood so for STILL seconds.
func typed(url: String, now: float) -> void:
	if url != _typed:
		_typed = url
		_typed_at = now


## Opens the connections whose turn it is, sends the question, reads what came; true when an address stands
## otherwise than before.
func poll(now: float) -> bool:
	if _typed != "" and now - _typed_at >= STILL:
		ask(_typed, now)
		_typed = ""
	var changed := false
	var open := 0
	for url: String in _asks:
		var a: Ask = _asks[url]
		if a.ws != null:
			changed = _follow(url, a, now) or changed
			if a.ws != null:
				open += 1
	for url: String in _asks:
		var a: Ask = _asks[url]
		if a.waiting and open < AT_ONCE:
			open += 1
			_open(url, a, now)
			changed = true
	return changed


## How the address `url` stands (the enum above); one typed or in turn counts as asked.
func state(url: String) -> int:
	var a: Ask = _asks.get(url)
	if a == null:
		return ASKING if url != "" and url == _typed and may_ask(url) else NONE
	return a.state


## What the server of `url` told (ServerFacts.read), {} when nothing.
func facts(url: String) -> Dictionary:
	var a: Ask = _asks.get(url)
	return a.facts if a != null else {}


## Drops every connection.
func close() -> void:
	for a: Ask in _asks.values():
		if a.ws != null:
			a.ws.close()
			a.ws = null
		a.waiting = false
	_typed = ""


func _open(url: String, a: Ask, now: float) -> void:
	a.waiting = false
	a.sent = false
	a.since = now
	a.ws = WebSocketPeer.new()
	a.ws.inbound_buffer_size = BUFFER
	a.ws.outbound_buffer_size = BUFFER
	Journal.debug("net", "asks a server what it is: %s" % url, true)
	if a.ws.connect_to_url(url) != OK:
		_end(url, a, SILENT, now)


## Polls the connection of `a`; true when it now stands otherwise.
func _follow(url: String, a: Ask, now: float) -> bool:
	a.ws.poll()
	var state := a.ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not a.sent:
		a.sent = true
		a.ws.put_packet(Protocol.encode(Protocol.request(Protocol.ABOUT, 1, [])))
	# What came before the close is read after it too.
	while a.ws.get_available_packet_count() > 0:
		var bytes := a.ws.get_packet()
		var msg := Protocol.decode(bytes) if bytes.size() <= ANSWER_MOST else []
		var told := ServerFacts.read(msg[1]) if msg.size() == 2 else {}
		if not told.is_empty():
			a.facts = told
			return _end(url, a, TOLD, now)
	if state == WebSocketPeer.STATE_CLOSED:
		var why := a.ws.get_close_reason()
		if why == Protocol.WHY_WAIT:
			# Asked too often: what was known of it stays.
			return _end(url, a, TOLD if not a.facts.is_empty() else NONE, now)
		return _end(url, a, OLD if why == Protocol.HELLO_FIRST else SILENT, now)
	if now - a.since > WAIT:
		return _end(url, a, SILENT, now)
	return false


func _end(url: String, a: Ask, state: int, now: float) -> bool:
	a.ws.close()
	a.ws = null
	a.ended = now
	a.state = state
	Journal.debug("net", "a server asked what it is: %s after %d ms (%s)" % [["", "", "told", "an old one", "no answer"][state],
		int((now - a.since) * 1000.0), url], true)
	return true
