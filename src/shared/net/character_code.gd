extends RefCounted
## The code of a character (decision 281, docs/systems/network/identity.md): sixteen symbols, and whoever has them is that
## character on every server. The code is not looked up anywhere: a key pair on the curve P-256 is worked out of it
## (`key_of`), the same on every device, a server knows the character by the hash of the public half (`name_of`) and the
## game proves by a signature that it holds the private one (`sign`, `signed`). So a code works on a new device with
## nothing kept for it on a server, and a server learns nothing it could come in with elsewhere.
##
## Fifteen symbols are random (68 bits), the last one is their check: a wrong symbol, or two in each other's place, are told
## at once. Who knows a public half could try codes against it, so a code becomes a key only after STRETCH bytes of
## hashing: about 80 bits of work, thousands of years for a thousand graphics cards.

const Seal := preload("res://src/shared/net/seal.gd")

## The symbols of a code: digits and capitals that no other symbol is mistaken for, in the game's font or by hand, and
## no vowels, so that no code says a word. Their number is prime: the check rests on it.
const SYMBOLS := "0123456789CFHJKMNPRTWXY"
const LENGTH := 16
## A code is shown and copied in groups of so many, a dash between.
const GROUP := 4
## What is typed for a symbol by mistake: letters like it, the Russian ones of the same look too.
const ALIKE := {"O": "0", "D": "0", "Q": "0", "I": "1", "L": "1", "Z": "2", "A": "4", "S": "5", "G": "6", "B": "8",
	"О": "0", "З": "3", "А": "4", "Б": "6", "В": "8", "С": "C", "Н": "H", "К": "K", "М": "M", "Р": "P", "Т": "T", "Х": "X",
	"У": "Y"}
## Bytes hashed to make the key of a code: a few ms on a PC, some 50 on a phone, once for a code (PlayerCode keeps the key).
const STRETCH := 1 << 20

## Bytes of the public half as a server is told it (a point of the curve: 4, x, y), and the most a signature takes.
const PUBLIC := 65
const SIGNATURE := 80

## The bytes round the private and the public half in their files (DER): written here, not read from what a socket sent.
static var _private_head := "30310201010420".hex_decode()
static var _private_tail := "a00a06082a8648ce3d030107".hex_decode()
static var _public_head := "3059301306072a8648ce3d020106082a8648ce3d030107034200".hex_decode()
static var _crypto := Crypto.new()


## A new code.
static func make() -> String:
	var n := SYMBOLS.length()
	var code := ""
	while code.length() < LENGTH - 1:
		for b in _crypto.generate_random_bytes(LENGTH):
			# The bytes past the last whole number of alphabets would make its first symbols likelier.
			if b < 256 - 256 % n and code.length() < LENGTH - 1:
				code += SYMBOLS[b % n]
	return code + _check(code)


## The symbol that makes the weighed sum of the code a multiple of their number: every place has a weight of its own, so one
## symbol changed, or two in each other's place, always spoil it.
static func _check(code: String) -> String:
	var n := SYMBOLS.length()
	var sum := 0
	for i in LENGTH - 1:
		sum += (i + 1) * SYMBOLS.find(code[i])
	for last in n:
		if (sum + LENGTH * last) % n == 0:
			return SYMBOLS[last]
	return ""


## The symbols of a code in what was typed or pasted: spaces, dashes and the case do not matter, a letter that looks like a
## symbol is that symbol (ALIKE); what is neither stays, for `wrong`.
static func symbols_of(text: String) -> String:
	var out := ""
	for c in text.to_upper():
		if c in " -–—_.\t\r\n":
			continue
		out += ALIKE.get(c, c)
	return out


## The code typed or pasted as `text`, "" when it is none: too short, too long, a strange symbol, a wrong check.
static func read(text: String) -> String:
	var code := symbols_of(text)
	if code.length() != LENGTH:
		return ""
	for c in code:
		if not c in SYMBOLS:
			return ""
	return code if _check(code) == code[LENGTH - 1] else ""


## `code` as it is shown and copied: in groups.
static func shown(code: String) -> String:
	var groups := PackedStringArray()
	for i in range(0, code.length(), GROUP):
		groups.append(code.substr(i, GROUP))
	return "-".join(groups)


## The key pair of `code`, null when it is none.
static func key_of(code: String) -> CryptoKey:
	if read(code) != code:
		return null
	# The code over and over, STRETCH bytes of it: each block hashed goes on from the one before.
	var many := code.to_ascii_buffer()
	while many.size() < STRETCH:
		many.append_array(many)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(many)
	var number := _crypto.hmac_digest(HashingContext.HASH_SHA256, hash.finish(), "the key of a character".to_utf8_buffer())
	# Under the number of the curve's points, whatever the hash.
	number[0] &= 0x7f
	var key := CryptoKey.new()
	var der := _private_head + number + _private_tail
	if key.load_from_string("-----BEGIN EC PRIVATE KEY-----\n%s\n-----END EC PRIVATE KEY-----\n" % Marshalls.raw_to_base64(der)) != OK:
		return null
	return key


## The public half of `key` as a server is told it, empty when it is no key of this kind.
static func public_of(key: CryptoKey) -> PackedByteArray:
	var text := ""
	for line in key.save_to_string(true).split("\n"):
		if not line.begins_with("-----"):
			text += line.strip_edges()
	var der := Marshalls.base64_to_raw(text)
	if der.size() != _public_head.size() + PUBLIC or der.slice(0, _public_head.size()) != _public_head:
		return PackedByteArray()
	return der.slice(_public_head.size())


## Whether `half` may be a public half: a point written in full.
static func is_public(half: Variant) -> bool:
	return half is PackedByteArray and half.size() == PUBLIC and half[0] == 4


## Who the owner of the public half is to a server: its hash, 64 hex digits.
static func name_of(half: PackedByteArray) -> String:
	return Seal.name_of(half)


## The signature of `words` by the owner of `key`.
static func sign(key: CryptoKey, words: PackedByteArray) -> PackedByteArray:
	return _crypto.sign(HashingContext.HASH_SHA256, _hash(words), key)


## Whether the owner of the public half signed `words` with `signature`.
static func signed(half: Variant, words: PackedByteArray, signature: Variant) -> bool:
	if not is_public(half) or not signature is PackedByteArray or signature.is_empty() or signature.size() > SIGNATURE:
		return false
	var key := CryptoKey.new()
	if key.load_from_string("-----BEGIN PUBLIC KEY-----\n%s\n-----END PUBLIC KEY-----\n"
			% Marshalls.raw_to_base64(_public_head + half), true) != OK:
		return false
	return _crypto.verify(HashingContext.HASH_SHA256, _hash(words), signature, key)


static func _hash(bytes: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()
