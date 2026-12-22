extends "res://tests/unit/test_case.gd"
## What tells servers who a player is (docs/systems/network/identity.md): the seal of a connection
## (Seal), the keys servers gave before it (OldKeys) and the device's key pair in its file
## (PlayerKey). What one who stands between a game and a server can do with them is in
## security_test, the whole join over sockets in server_test.

const Seal := preload("res://src/shared/net/seal.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")

const HELLO := "hello as it was sent"

## Two devices' key pairs: made once, each takes 30 ms and more.
var device := Seal.make_key()
var other := Seal.make_key()


func run() -> void:
	_test_halves()
	_test_messages()
	_test_wrong_messages()
	_test_proof()
	_test_old_keys()
	_test_player_key()


## The two ends of a connection sealed with `secret`: [the game's, the server's].
func _ends(secret: PackedByteArray, hello := HELLO) -> Array[Seal]:
	return [Seal.new(secret, hello.to_utf8_buffer(), false), Seal.new(secret, hello.to_utf8_buffer(), true)]


## What Seal.put sends for `text`, without a socket.
func _sealed(seal: Seal, text: String) -> PackedByteArray:
	var bytes := text.to_utf8_buffer()
	seal._sent += 1
	return bytes + seal._tag(seal._out, seal._sent - 1, bytes)


## The public half goes as 256 bytes and names its player; what is hidden in it only the
## device's own key reads, and what cannot be read gives a secret nobody knows.
func _test_halves() -> void:
	var half := Seal.public_of(device)
	_check(Seal.is_public(half) and Seal.name_of(half) == Seal.name_of(Seal.public_of(device)) and Seal.name_of(half).length() == 64
		and Seal.name_of(half) != Seal.name_of(Seal.public_of(other)), "a device's public half names it, another's another")
	var secret := Seal.random(Seal.SECRET)
	var hidden := Seal.hide(half, secret)
	_check(hidden.size() == Seal.PUBLIC and Seal.found(device, hidden) == secret, "the secret hidden in the public half is read by the device")
	var wrong := Seal.found(other, hidden)
	_check(wrong.size() == Seal.SECRET and wrong != secret and wrong != Seal.found(other, hidden),
		"another device reads none, and gets a random one each time")
	_check(Seal.found(device, PackedByteArray([1, 2, 3])).size() == Seal.SECRET and Seal.found(device, Seal.hide(half, Seal.random(5))).size() == Seal.SECRET,
		"nor does the device read one of another size")
	var even := half.duplicate()
	even[-1] -= 1
	var small := half.duplicate()
	small[0] = 1
	for v: Variant in [null, "x".repeat(Seal.PUBLIC), PackedByteArray(), half.slice(1), half + PackedByteArray([1]), even, small]:
		_check(not Seal.is_public(v) and (not v is PackedByteArray or Seal.hide(v, secret).is_empty()),
			"what is no public half is not taken for one: %s" % str(v).left(40))


## Messages go both ways, each told right by its tag; one let go unread moves the count on.
func _test_messages() -> void:
	var e := _ends(Seal.random(Seal.SECRET))
	var right := true
	for i in 5:
		right = right and e[1].open(_sealed(e[0], "from the game %d" % i)).get_string_from_utf8() == "from the game %d" % i
		right = right and e[0].open(_sealed(e[1], "from the server %d" % i)).get_string_from_utf8() == "from the server %d" % i
	_check(right, "messages go both ways in turn")
	_sealed(e[0], "dropped by the server's pace")
	e[1].skip()
	_check(e[1].open(_sealed(e[0], "after it")).get_string_from_utf8() == "after it", "one let go unread does not spoil the next")
	var ws := WebSocketPeer.new()
	_check(e[0].put(ws, "nowhere".to_utf8_buffer()) != OK and e[1].open(_sealed(e[0], "after it")).get_string_from_utf8() == "after it",
		"one the socket did not take is not counted")


## A message changed, sent twice, out of turn, back to who sent it, from another connection or
## with no tag at all is not taken.
func _test_wrong_messages() -> void:
	var secret := Seal.random(Seal.SECRET)
	var taken: Array[String] = []
	var first := _sealed(_ends(secret)[0], "one")
	for i in first.size():
		var changed := first.duplicate()
		changed[i] ^= 1 << (i % 8)
		if not _ends(secret)[1].open(changed).is_empty():
			taken.append("byte %d changed" % i)
	var e := _ends(secret)
	var one := _sealed(e[0], "one")
	var two := _sealed(e[0], "two")
	if not e[1].open(two).is_empty():
		taken.append("the second first")
	e = _ends(secret)
	e[1].open(one)
	if not e[1].open(one).is_empty():
		taken.append("twice")
	if not _ends(secret)[0].open(one).is_empty():
		taken.append("back to its sender")
	for made: Array in [[secret, "another hello"], [Seal.random(Seal.SECRET), HELLO]]:
		if not _ends(made[0], made[1])[1].open(one).is_empty():
			taken.append("from another connection")
	for bytes: PackedByteArray in [PackedByteArray(), "x".to_utf8_buffer(), one.slice(0, one.size() - Seal.TAG), one.slice(one.size() - Seal.TAG)]:
		if not _ends(secret)[1].open(bytes).is_empty():
			taken.append("%d bytes with no tag" % bytes.size())
	_check(taken.is_empty(), "no message is taken that is not as it was sent, in its turn: %s" % [taken])


## The password is shown to be known without being told, and only for this connection.
func _test_proof() -> void:
	var e := _ends(Seal.random(Seal.SECRET))
	_check(e[0].proof("тайна") == e[1].proof("тайна") and e[0].proof("тайна").size() == Seal.TAG, "both ends make the same of the password")
	_check(e[0].proof("тайна") != e[1].proof("Тайна") and e[0].proof("") != e[1].proof(" ")
		and e[0].proof("тайна") != _ends(Seal.random(Seal.SECRET))[1].proof("тайна"), "another password, or another connection, another")


## The keys servers gave: read by a server that has a record named after one, by nobody else,
## even one that knows how the record is named but shows no key.
func _test_old_keys() -> void:
	var e := _ends(Seal.random(Seal.SECRET))
	var keys: Array[String] = []
	for i in 3:
		keys.append(Seal.random(16).hex_encode())
	var names := keys.map(func(k: String) -> String: return k.sha256_text().left(OldKeys.NAMED))
	var hidden := OldKeys.hide(e[0], keys)
	_check(OldKeys.is_hidden(hidden) and hidden.size() == 3 * OldKeys.EACH and OldKeys.is_hidden(PackedByteArray()), "the keys go hidden, none is nothing")
	_check(Array(OldKeys.find(e[1], hidden, [names[2], "0".repeat(OldKeys.NAMED), names[0]])) == [keys[2], keys[0]],
		"a server finds those its records are named after")
	_check(OldKeys.find(e[1], hidden, []).is_empty() and OldKeys.find(e[1], hidden, ["0".repeat(OldKeys.NAMED)]).is_empty()
		and OldKeys.find(_ends(Seal.random(Seal.SECRET))[1], hidden, names).is_empty(), "and no others, nor on another connection")
	var text := hidden.hex_encode()
	_check(not keys.any(func(k: String) -> bool: return text.contains(k)) and not names.any(func(n: String) -> bool: return text.contains(n)),
		"neither a key nor what it is named by is in what goes over the wire")
	# One who read the names in the world's folder, but has no key.
	var forged := e[0].mark("old", names[0]) + Seal.random(Seal.TAG)
	_check(OldKeys.is_hidden(forged) and OldKeys.find(e[1], forged, names).is_empty(), "the record's name alone shows no key")
	for v: Variant in [null, "x".repeat(OldKeys.EACH), hidden.slice(1), Seal.random(OldKeys.EACH * (OldKeys.MOST + 1))]:
		_check(not OldKeys.is_hidden(v), "what has another shape is not looked through: %s" % str(v).left(40))
	var many: Array[String] = []
	for i in OldKeys.MOST + 5:
		many.append(Seal.random(16).hex_encode())
	_check(OldKeys.hide(e[0], many).size() == OldKeys.MOST * OldKeys.EACH, "at most MOST are shown")
	_check(OldKeys.is_key(keys[0]) and ["", "k", keys[0].to_upper() + "A", keys[0].left(31) + "g", "-" + keys[0].substr(1), "+" + keys[0].substr(1),
		"A" + keys[0].substr(1), keys[0] + "0"].all(func(k: String) -> bool: return not OldKeys.is_key(k)), "a key is 32 small hex digits")


## The device's key pair is made once and read from its file from then on; a file that cannot be
## read is set aside, not written over.
func _test_player_key() -> void:
	var was := PlayerKey.path
	PlayerKey.path = "user://test_player.key"
	PlayerKey._made = null
	for p: String in [PlayerKey.path, PlayerKey.path + ".bad"]:
		DirAccess.remove_absolute(p)
	var half := Seal.public_of(PlayerKey.mine())
	_check(Seal.is_public(half) and FileAccess.file_exists(PlayerKey.path) and not FileAccess.file_exists(PlayerKey.path + ".tmp"),
		"the first time the device's key is made and written")
	if OS.has_feature("linux"):
		_check(FileAccess.get_unix_permissions(PlayerKey.path) == FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER,
			"for its owner alone to read: %o" % FileAccess.get_unix_permissions(PlayerKey.path))
	_check(Seal.public_of(PlayerKey.mine()) == half, "asked again it is the same")
	PlayerKey._made = null
	_check(Seal.public_of(PlayerKey.mine()) == half, "and after the game started again")
	for bad: String in ["", "junk", device.save_to_string(true)]:
		PlayerKey._made = null
		var f := FileAccess.open(PlayerKey.path, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		var made := Seal.public_of(PlayerKey.mine())
		_check(Seal.is_public(made) and made != half and FileAccess.get_file_as_string(PlayerKey.path + ".bad") == bad
			and Seal.public_of(PlayerKey._read()) == made, "a file that holds no key pair is set aside and a new one made: %s" % bad.left(20))
	for p: String in [PlayerKey.path, PlayerKey.path + ".bad"]:
		DirAccess.remove_absolute(p)
	PlayerKey._made = null
	PlayerKey.path = was
