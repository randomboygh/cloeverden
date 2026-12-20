extends RefCounted
## The server's voice in the home network (src/shared/net/lan.gd, docs/systems/network/
## lan.md): answers the games' questions on Lan.ASK_PORT with the server's card and
## broadcasts the card every Lan.ANNOUNCE seconds to Lan.HEAR_PORT. ServerMain opens it
## once it listens (unless Config.lan is off or it listens only on this machine) and polls
## it each frame. A question is answered only from an address of a home network
## (Lan.is_private), once per REPLY_GAP seconds an address and REPLIES_MOST a second in
## all, so a flood of questions makes no flood of answers (docs/security/). When another
## server of this machine has the question port, this one only broadcasts.

const Journal := preload("res://src/shared/log/journal.gd")
const Lan := preload("res://src/shared/net/lan.gd")

## Seconds between two answers to one address; answers a second at most.
const REPLY_GAP := 0.5
const REPLIES_MOST := 32
## Questions read in one poll at most (the rest wait for the next frame).
const READ_MOST := 64

var _socket := PacketPeerUDP.new()
## The ports and the addresses broadcast to (a test points them elsewhere).
var ask_port := Lan.ASK_PORT
var hear_port := Lan.HEAR_PORT
var targets := PackedStringArray()
## The question port is ours (else only broadcasts).
var hears := false
var _next_announce := 0.0
var _answered_at := {}
var _second := -1
var _in_second := 0
## Answers sent and questions left unanswered (tests, the journal).
var answers := 0
var refused := 0


## Binds the question port; false when it could not (the card is still broadcast).
func open() -> bool:
	_socket.set_broadcast_enabled(true)
	var err := _socket.bind(ask_port)
	hears = err == OK
	if targets.is_empty():
		targets = Lan.broadcasts()
	if hears:
		Journal.info("net", "lan: answering on udp port %d" % ask_port)
	else:
		Journal.info("net", "lan: udp port %d is taken (%s), only broadcasting" % [ask_port, error_string(err)])
	return hears


func close() -> void:
	_socket.close()
	hears = false


## Answers the questions waiting and broadcasts the card when its time comes; `card_of`
## gives Lan.card's bytes now (asked only when something is sent), `now` in seconds.
func poll(card_of: Callable, now: float) -> void:
	var card := PackedByteArray()
	var read := 0
	while hears and _socket.get_available_packet_count() > 0 and read < READ_MOST:
		read += 1
		var bytes := _socket.get_packet()
		var ip := _socket.get_packet_ip()
		var port := _socket.get_packet_port()
		if not Lan.is_ask(bytes):
			continue
		if not _may_answer(ip, now):
			refused += 1
			continue
		if card.is_empty():
			card = card_of.call()
		_send(card, ip, port)
		answers += 1
	if now >= _next_announce:
		_next_announce = now + Lan.ANNOUNCE
		if card.is_empty():
			card = card_of.call()
		for t in targets:
			_send(card, t, hear_port)


## Whether a question from `ip` gets an answer now (a home network's address, not too often).
func _may_answer(ip: String, now: float) -> bool:
	if not Lan.is_private(ip):
		return false
	if now - float(_answered_at.get(ip, -INF)) < REPLY_GAP:
		return false
	var s := int(now)
	if s != _second:
		_second = s
		_in_second = 0
	if _in_second >= REPLIES_MOST:
		return false
	_in_second += 1
	_answered_at[ip] = now
	if _answered_at.size() > 256:
		for k: String in _answered_at.keys():
			if now - float(_answered_at[k]) >= REPLY_GAP:
				_answered_at.erase(k)
	return true


func _send(bytes: PackedByteArray, ip: String, port: int) -> void:
	if _socket.set_dest_address(ip, port) == OK:
		_socket.put_packet(bytes)
