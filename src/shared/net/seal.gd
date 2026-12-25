extends RefCounted
## The seal of a connection to a server (decision 245, docs/systems/network/identity.md). A player is known to servers
## by the key pair of their device (PlayerKey): the public half, said in HELLO, tells who they are, the private half never
## leaves the device. So a server that only calls itself another's world gets nothing it could come in there with. The
## server hides a secret made for this connection in the public half (`hide`), which only the device can read (`found`).
## From then on each message, both ways, ends with a tag of TAG bytes made of that secret, the HELLO as it was sent, the
## message and its number in turn. Whoever stands between the two may pass the messages on, as the network does; a
## message changed, added, left out or sent twice has a wrong tag, and the connection is closed. The messages are not
## encrypted: `wss://` does that.

## Bits of a device's key, and bytes of its public half as HELLO carries it: the modulus alone, the exponent is always
## 65537.
const BITS := 2048
const PUBLIC := 256
## Random bytes of a HELLO, so no two are the same, and of a connection's secret.
const SALT := 16
const SECRET := 32
## Bytes of the tag at the end of each message.
const TAG := 16
## What begins the key a server keeps a player by (Account.key), before the hash that tells who they are: name_of of
## their device's, or the hash of a key servers gave before there were such (OldKeys).
const KEPT := "h:"

## The bytes round the modulus in the public half's file (DER): written here, not read from what a socket sent.
static var _head := "30820122300d06092a864886f70d01010105000382010f003082010a0282010100".hex_decode()
static var _tail := "0203010001".hex_decode()
## One for all: each new one gathers its randomness anew.
static var _crypto := Crypto.new()

var _root: PackedByteArray
var _out: PackedByteArray
var _in: PackedByteArray
## Messages sent and taken so far: the number of the next one, each way.
var _sent := 0
var _taken := 0
var _mac := HMACContext.new()
var _number := PackedByteArray()


## The seal made of `secret` and the bytes of the HELLO, for the `server` or for the game.
func _init(secret: PackedByteArray, hello: PackedByteArray, server: bool) -> void:
	_root = _crypto.hmac_digest(HashingContext.HASH_SHA256, secret, hello)
	var from_game := _crypto.hmac_digest(HashingContext.HASH_SHA256, _root, "game".to_utf8_buffer())
	var from_server := _crypto.hmac_digest(HashingContext.HASH_SHA256, _root, "server".to_utf8_buffer())
	_out = from_server if server else from_game
	_in = from_game if server else from_server
	_number.resize(8)


## Sends `bytes` over `ws` with their tag; the socket's error (a message it did not take is not counted).
func put(ws: WebSocketPeer, bytes: PackedByteArray) -> Error:
	var err := ws.put_packet(bytes + _tag(_out, _sent, bytes))
	if err == OK:
		_sent += 1
	return err


## The message in `bytes` as they came, its tag taken off; empty when the tag is not the one it should have.
func open(bytes: PackedByteArray) -> PackedByteArray:
	var n := bytes.size() - TAG
	if n <= 0:
		return PackedByteArray()
	var message := bytes.slice(0, n)
	var due := _tag(_in, _taken, message)
	_taken += 1
	if due.size() != TAG:
		return PackedByteArray()
	# Both halves are always compared: the time does not tell how much of a tag was right.
	var differs := (due.decode_u64(0) ^ bytes.decode_u64(n)) | (due.decode_u64(8) ^ bytes.decode_u64(n + 8))
	return message if differs == 0 else PackedByteArray()


## A message came and is let go unread: the next one still has its own number.
func skip() -> void:
	_taken += 1


## What shows that the player knows `password` without telling it.
func proof(password: String) -> PackedByteArray:
	return mark("password", password)


## TAG bytes made of the seal's secret and `text`, for the use `word` alone (OldKeys): the other side makes the same,
## nobody else can.
func mark(word: String, text: String) -> PackedByteArray:
	return _crypto.hmac_digest(HashingContext.HASH_SHA256, _root, (word + ":" + text).to_utf8_buffer()).slice(0, TAG)


func _tag(key: PackedByteArray, number: int, bytes: PackedByteArray) -> PackedByteArray:
	_number.encode_u64(0, number)
	_mac.start(HashingContext.HASH_SHA256, key)
	_mac.update(_number)
	_mac.update(bytes)
	return _mac.finish().slice(0, TAG)


## A new key pair: 30 ms on a PC, up to some seconds in a browser (PlayerKey lets the page make it there).
static func make_key() -> CryptoKey:
	return _crypto.generate_rsa(BITS)


## The public half of `key` as HELLO carries it (PUBLIC bytes), empty when it is no key of this kind.
static func public_of(key: CryptoKey) -> PackedByteArray:
	var text := ""
	for line in key.save_to_string(true).split("\n"):
		if not line.begins_with("-----"):
			text += line.strip_edges()
	var der := Marshalls.base64_to_raw(text)
	if der.size() != _head.size() + PUBLIC + _tail.size() or der.slice(0, _head.size()) != _head \
			or der.slice(_head.size() + PUBLIC) != _tail:
		return PackedByteArray()
	return der.slice(_head.size(), _head.size() + PUBLIC)


## Whether `half` may be a public half: PUBLIC bytes, a whole number of BITS bits, odd.
static func is_public(half: Variant) -> bool:
	return half is PackedByteArray and half.size() == PUBLIC and half[0] >= 0x80 and half[PUBLIC - 1] % 2 == 1


## Who the owner of the public half is to a server: its hash, 64 hex digits.
static func name_of(half: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(half)
	return hash.finish().hex_encode()


static func random(bytes: int) -> PackedByteArray:
	return _crypto.generate_random_bytes(bytes)


## `secret` as only the owner of the public half can read it, empty when that is no key.
static func hide(half: PackedByteArray, secret: PackedByteArray) -> PackedByteArray:
	if not is_public(half):
		return PackedByteArray()
	var key := CryptoKey.new()
	if key.load_from_string("-----BEGIN PUBLIC KEY-----\n%s\n-----END PUBLIC KEY-----\n"
			% Marshalls.raw_to_base64(_head + half + _tail), true) != OK:
		return PackedByteArray()
	return _crypto.encrypt(key, secret)


## The secret hidden for the owner of `key`. One that cannot be read becomes a random one: the tags then do not match, and
## the server is not told which of the two it was (it could learn from that what other secrets hold).
static func found(key: CryptoKey, hidden: PackedByteArray) -> PackedByteArray:
	var secret := _crypto.decrypt(key, hidden) if hidden.size() == PUBLIC else PackedByteArray()
	return secret if secret.size() == SECRET else random(SECRET)
