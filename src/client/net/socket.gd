extends RefCounted
## The client's connection to a server over the network (plan/architecture/server.md,
## С3): a WebSocket the Connection's bytes go through (its transport), polled each frame
## for what came in (Connection.receive). Opened with the server's address, it says
## hello once the socket is open (`hello`: Protocol.HELLO, in plain), seals the connection
## with the server's answer (Seal) and asks to be let in (Protocol.ENTER); what else is
## sent before that waits in a queue. It tells how the connection stands: `opened`, then
## `closed` with the code and the words the server closed with (Server's codes; -1 and
## "" when the connection was lost or the server is not there). A client over a socket
## gets a request's reply later, through `Reply.then`. Once `watching` (the welcome
## came), it says PING when it has sent nothing for Protocol.PING_EVERY seconds, and takes
## the connection for lost when it hears nothing for Protocol.DEAD_AFTER (2026-11-27 audit
## NET-14). A message without the seal's right tag is not the server's: lost too.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const Connection := preload("res://src/client/net/connection.gd")
const Content := preload("res://src/shared/content/content.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## Bytes a frame may hold each way (the chunks of С3.2 are large).
const BUFFER := 4 << 20

## The socket is open: what waited went out.
signal opened
## The socket closed, with the server's code and words.
signal closed(code: int, reason: String)

var ws := WebSocketPeer.new()
## The client's side of the protocol over this socket.
var net: Connection
var url := ""
## The socket closed (see closed), with this code and these words (-1 and "" when the
## connection was lost or never made).
var ended := false
var close_code := -1
var close_reason := ""
## The connection's seal, null until the server answered the hello.
var seal: Seal
## The HELLO as it goes over the wire (the seal is made of it too), the device's key that
## says it, the character who comes in (hello's `who`), what else ENTER takes, and the reply `hello` gave out.
var _hello := PackedByteArray()
var _key: CryptoKey
var _who := {}
var _entering: Array = []
var _entered: Connection.Reply
var _queue: Array[PackedByteArray] = []
var _open := false
## Polls left before the close asked by leave (the goodbye goes first: a close frame
## would go before the data queued).
var _close_in := -1
## The server welcomed the player: the socket pings and watches for silence. When it
## last sent and last heard anything (Time.get_ticks_msec), and the seconds those wait
## (Protocol's; a test makes them small).
var watching := false
var ping_every := Protocol.PING_EVERY
var dead_after := Protocol.DEAD_AFTER
var _sent_at := 0
var _heard_at := 0


func _init() -> void:
	# A method, not a lambda: a Callable to a method does not hold the socket, so the
	# socket and its connection are freed together.
	net = Connection.new(_transport)
	ws.inbound_buffer_size = BUFFER
	ws.outbound_buffer_size = BUFFER
	ws.max_queued_packets = 4096


## Starts connecting to `address` ("ws://host:port"); the error if it is not an address.
func open(address: String) -> Error:
	url = address
	return ws.connect_to_url(address)


## Who the player is: `name`, on the device with key pair `key` (Protocol.HELLO), then, the
## connection sealed, what `enter` takes, and their character: `who`, {"key": the key pair of its code, "moves",
## "entered", "asks"} (CharacterCode.show); none is the device's first one (CharacterCode.of_device). The welcome or
## the refusal comes as the reply.
func hello(key: CryptoKey, name: String, password := "", mods := "", looks := {}, old: Array[String] = [], who := {}) -> Connection.Reply:
	_key = key
	_who = who if not who.is_empty() else {"key": CharacterCode.key_of(CharacterCode.of_device(key))}
	_entering = [password, mods, looks, old]
	_entered = Connection.Reply.new()
	say_hello([Protocol.VERSION, Protocol.code_version(), name, Seal.public_of(key), Seal.random(Seal.SALT)])
	return _entered


## The first message, in plain: HELLO with `args`.
func say_hello(args: Array) -> void:
	_hello = Protocol.encode(Protocol.request(Protocol.HELLO, 0, args))
	_sent_at = Time.get_ticks_msec()
	if _open:
		ws.put_packet(_hello)


## Asks to be let in (Protocol.ENTER) over the sealed connection: `mods` names the mods' files
## the game plays with (its own or a server's, Content.playing, when not given), `looks` the looks a new
## character takes (Looks), `old` the keys servers gave the player before (OldKeys). The character is hello's.
func enter(password := "", mods := "", looks := {}, old: Array[String] = []) -> Connection.Reply:
	return net.request(Protocol.ENTER, [seal.proof(password), mods if mods != "" else Content.playing(), looks,
		OldKeys.hide(seal, old),
		CharacterCode.show(seal, _who.key, _who.get("moves", []), _who.get("entered", false), _who.get("asks", false))])


## The server's answer to the hello, the one message it says in plain: the connection is
## sealed and the player asks to be let in, or the refusal is the reply `hello` gave out.
func _answered(msg: Array) -> void:
	if msg.size() != 2 or not msg[0] is int or msg[0] != 0 or _entered == null:
		return
	var v: Variant = msg[1]
	if not v is Dictionary or v.get("ok") != true or not v.get("secret") is PackedByteArray:
		_entered.resolve(v)
		return
	seal = Seal.new(Seal.found(_key, v.secret), _hello, false)
	var waited := _queue
	_queue = []
	enter.callv(_entering).then(_entered.resolve)
	for b in waited:
		seal.put(ws, b)


## Takes what came in and sends what waited; call every frame.
func poll() -> void:
	ws.poll()
	if ended:
		# Closed, or given up (_lost): what still comes is nobody's.
		return
	var state := ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not _open:
		_open = true
		if not _hello.is_empty():
			ws.put_packet(_hello)
		opened.emit()
	var now := Time.get_ticks_msec()
	# What came before a close (a refusal's reply) is still read after it.
	while ws.get_available_packet_count() > 0:
		_heard_at = now
		if seal == null:
			_answered(Protocol.decode(ws.get_packet()))
			continue
		var bytes := seal.open(ws.get_packet())
		if bytes.is_empty():
			Journal.warn("net", "a message came that is not the server's: the connection is taken for lost")
			ws.close()
			_lost()
			return
		net.receive(bytes)
	if watching and _open and _close_in < 0:
		if now - _heard_at > dead_after * 1000.0:
			# The server is not there any more (or this side was away): lost, as a
			# connection the browser saw drop.
			Journal.warn("net", "nothing heard from the server for %d s: the connection is taken for lost" % int((now - _heard_at) / 1000.0))
			ws.close()
			_lost()
			return
		if now - _sent_at > ping_every * 1000.0:
			net.send(Protocol.PING, [])
	if _close_in >= 0 and state == WebSocketPeer.STATE_OPEN:
		_close_in -= 1
		if _close_in < 0:
			ws.close(1000, "bye")
	if state == WebSocketPeer.STATE_CLOSED:
		_open = false
		ended = true
		close_code = ws.get_close_code()
		close_reason = ws.get_close_reason()
		closed.emit(close_code, close_reason)


## Seconds since the server was last heard.
func quiet() -> float:
	return (Time.get_ticks_msec() - _heard_at) / 1000.0


## The connection is given up without waiting for the socket to close: `closed` with -1.
func _lost() -> void:
	_open = false
	ended = true
	close_code = -1
	close_reason = ""
	closed.emit(close_code, close_reason)


## Starts watching (see watching) from now: the welcome came.
func watch() -> void:
	watching = true
	_heard_at = Time.get_ticks_msec()
	_sent_at = _heard_at


## Says goodbye (Protocol.BYE) and closes, a few polls later.
func leave() -> void:
	if _open and _close_in < 0:
		net.send(Protocol.BYE, [])
		_close_in = 2


func _transport(bytes: PackedByteArray) -> Variant:
	_sent_at = Time.get_ticks_msec()
	if seal == null:
		_queue.append(bytes)
	elif ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		seal.put(ws, bytes)
	return null
