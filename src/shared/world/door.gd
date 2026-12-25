extends RefCounted
## The door of a world that is being played on this computer (2ю item 5, decision 245). Whoever plays it (a server of its
## own, the one made in the game, the game itself in single player: WorldHold) listens on a port of this machine alone and
## writes the port and a secret word into the world's mark (RunMark). Another process that wants the same world asks there
## (Knock): a mark is left by one that crashed too, but the door of a dead process is shut, so nobody is kept out of a
## world by it, and no two write one world. Through the same door the game looks after a server that runs without a window
## apart from it (HostDoor answers, ApartServer asks).
##
## Whoever comes says the word first, WORD bytes; nothing of one who does not is read, and they are put out. The word is
## for the programs of this account alone (the mark's file). Then dictionaries go both ways, each as the number of its bytes
## and the bytes of its value (never an object): an ask says what in `ask` (below), and an answer is sent only for an ask,
## so nothing piles up for a game that stands still.

## What can be asked. Any door says of whom it is (`card`); the others only a server of its own answers (HostDoor).
const WHO := "who"
const LOOK := "look"
const RUN := "run"
const SET := "set"
const KEYS := "keys"
const HOST := "host"
const OWN := "own"

const HERE := "127.0.0.1"
## Letters of the word.
const WORD := 32
## Bytes of an ask and of an answer at most.
const ASK_MOST := 1 << 20
const ANSWER_MOST := 4 << 20
## Those let stand at the door at once, and the seconds each has to say the word.
const GUESTS := 8
const SAY_WITHIN := 5.0

## The doors open in this process: their word -> what they say of themselves.
static var _open := {}

var port := 0
var word := ""
## Who plays the world behind the door: {"who" ("server", "hosted", "game"), "pid", "build"}.
var card := {}
## Answers whatever is asked but WHO: Callable(ask: Dictionary) -> Dictionary; not valid for a door that says no more.
var answer := Callable()
## SAY_WITHIN, less in a test.
var patience := SAY_WITHIN
var _tcp := TCPServer.new()
var _guests: Array[Line] = []


## One end of a line through a door.
class Line extends RefCounted:
	var stream: StreamPeerTCP
	## Bytes of a message taken at most.
	var most := 0
	## When the line began (msec), and whether the word was said on it: messages are read only then.
	var since := Time.get_ticks_msec()
	var known := false
	var _in := PackedByteArray()
	var _out := PackedByteArray()

	func _init(s: StreamPeerTCP, bytes: int) -> void:
		stream = s
		most = bytes

	func put(d: Dictionary) -> void:
		var body := var_to_bytes(d)
		var size := PackedByteArray([0, 0, 0, 0])
		size.encode_u32(0, body.size())
		put_bytes(size)
		put_bytes(body)

	func put_bytes(bytes: PackedByteArray) -> void:
		_out.append_array(bytes)

	## Sends what waits and takes what came; false once the line is over.
	func poll() -> bool:
		stream.poll()
		if stream.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return false
		var here := stream.get_available_bytes()
		if here > 0:
			var got := stream.get_partial_data(here)
			if got[0] != OK:
				return false
			_in.append_array(got[1])
		if not _out.is_empty():
			var sent := stream.put_partial_data(_out)
			if sent[0] != OK:
				return false
			_out = _out.slice(sent[1])
		return not known or _in.size() < 4 or _in.decode_u32(0) <= most

	## The next message that came whole, null for none; what is no dictionary comes as an empty one.
	func take() -> Variant:
		if not known or _in.size() < 4:
			return null
		var size := _in.decode_u32(0)
		if size > most or _in.size() < 4 + size:
			return null
		var v: Variant = bytes_to_var(_in.slice(4, 4 + size)) if size >= 4 else null
		_in = _in.slice(4 + size)
		return v if v is Dictionary else {}

	## Hears `word` said first on the line; false when it was another. `known` once it was.
	func hear(word: String) -> bool:
		if known or _in.size() < WORD:
			return true
		known = Crypto.new().constant_time_compare(word.to_ascii_buffer(), _in.slice(0, WORD))
		_in = _in.slice(WORD)
		return known

	func close() -> void:
		stream.disconnect_from_host()


## Opens the door of the process that plays a world as `who`; whether it is open.
func open(who: String, build: String) -> bool:
	if _tcp.listen(0, HERE) != OK:
		return false
	port = _tcp.get_local_port()
	word = Crypto.new().generate_random_bytes(WORD / 2).hex_encode()
	card = {"who": who, "pid": OS.get_process_id(), "build": build}
	_open[word] = card
	return true


func close() -> void:
	_open.erase(word)
	for g in _guests:
		# What was answered last goes out still.
		g.poll()
		g.close()
	_guests.clear()
	_tcp.stop()
	port = 0


## What the door of this very process whose word is `its_word` says of itself, {} when it is none of its own.
static func here(its_word: String) -> Dictionary:
	return _open.get(its_word, {})


## Lets in whoever came, hears them and answers; called every frame.
func poll() -> void:
	while _tcp.is_connection_available():
		var stream := _tcp.take_connection()
		if _guests.size() < GUESTS:
			_guests.append(Line.new(stream, ASK_MOST))
		else:
			stream.disconnect_from_host()
	for g: Line in _guests.duplicate():
		if not _serve(g):
			g.close()
			_guests.erase(g)


## Hears guest `g` and answers; false for one who goes.
func _serve(g: Line) -> bool:
	if not g.poll() or not g.hear(word):
		return false
	if not g.known:
		return Time.get_ticks_msec() - g.since < patience * 1000.0
	var said: Variant = g.take()
	if said == null:
		return true
	while said != null:
		if said.get("ask") is String and said.ask == WHO:
			g.put(card)
		else:
			var out: Variant = answer.call(said) if answer.is_valid() else {}
			g.put(out if out is Dictionary else {})
		said = g.take()
	return g.poll()
