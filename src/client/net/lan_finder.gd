extends RefCounted
## The servers of the home network, for «Присоединиться» (src/shared/net/lan.gd, docs/
## systems/network/lan.md): asks every Lan.ASK_EVERY seconds by a broadcast to
## Lan.ASK_PORT and hears the answers and the servers' own broadcasts on Lan.HEAR_PORT
## (on a port of its own when another game of this computer has that one: then only the
## answers come). A server not heard for Lan.FORGET_AFTER seconds leaves the list. Not in
## the browser (`works`).

const Journal := preload("res://src/shared/log/journal.gd")
const Lan := preload("res://src/shared/net/lan.gd")

## Packets read in one poll at most.
const READ_MOST := 64

var _socket := PacketPeerUDP.new()
## The ports and the addresses asked (a test points them elsewhere).
var ask_port := Lan.ASK_PORT
var hear_port := Lan.HEAR_PORT
var targets := PackedStringArray()
## The servers heard, by address: Lan.card_of's dictionary and `seen` (seconds).
var found := {}
var _next_ask := 0.0
var _open := false


## Whether this build can look (not the browser).
static func works() -> bool:
	return not OS.has_feature("web")


func open() -> void:
	if _open or not works():
		return
	_socket.set_broadcast_enabled(true)
	var err := _socket.bind(hear_port)
	if err != OK:
		err = _socket.bind(0)
	_open = err == OK
	if targets.is_empty():
		targets = Lan.broadcasts()
	Journal.info("net", "lan: looking for servers (%s)" % ("port %d" % _socket.get_local_port() if _open else error_string(err)))


func close() -> void:
	_socket.close()
	_open = false


## Asks when its time comes, reads what came; true when the list changed. `now` in seconds.
func poll(now: float) -> bool:
	if not _open:
		return false
	var changed := false
	if now >= _next_ask:
		_next_ask = now + Lan.ASK_EVERY
		for t in targets:
			if _socket.set_dest_address(t, ask_port) == OK:
				_socket.put_packet(Lan.ask())
	var read := 0
	while _socket.get_available_packet_count() > 0 and read < READ_MOST:
		read += 1
		var bytes := _socket.get_packet()
		var c := Lan.card_of(bytes, _socket.get_packet_ip())
		if c.is_empty():
			continue
		var old: Dictionary = found.get(c.url, {})
		c.seen = now
		if old.is_empty() or _differs(old, c):
			changed = true
		found[c.url] = c
	for url: String in found.keys():
		if now - float(found[url].seen) > Lan.FORGET_AFTER:
			found.erase(url)
			changed = true
	return changed


## The servers heard, by name and address.
func servers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in found.values():
		out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.title < b.title if a.title != b.title else a.url < b.url)
	return out


static func _differs(a: Dictionary, b: Dictionary) -> bool:
	for k in ["title", "online", "most", "password", "same", "pvp", "newcomer"]:
		if a.get(k) != b.get(k):
			return true
	return false
