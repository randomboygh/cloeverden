extends RefCounted
## The keys servers gave players before a player was known by their device's key pair (Seal; games before protocol 16): 32 hex
## digits each, which the game keeps by the server's address (ServerList), and a server as the hash a player's record is
## named after. A game shows a server all it has when it comes in, whatever the address, so the character found by one
## of them goes over to the device's key (Server._come_over). Each is shown in a way only one who has that very hash can
## read: a server that calls itself another's world has none of them and gets nothing; whoever holds a copy of the world's
## folder could read them, until the player has come in to the world itself once.
## Nothing makes such keys any more.

const Seal := preload("res://src/shared/net/seal.gd")

## Keys shown to a server at most, and the bytes each takes: its mark and the key under a mask.
const MOST := 64
const EACH := 2 * Seal.TAG
## Letters of the hash a player's record is named after (ServerStore.player_file).
const NAMED := 32


## The `keys` as ENTER carries them.
static func hide(seal: Seal, keys: Array[String]) -> PackedByteArray:
	var out := PackedByteArray()
	for key: String in keys.slice(0, MOST):
		var name := key.sha256_text().left(NAMED)
		out.append_array(seal.mark("old", name))
		out.append_array(_masked(key.hex_decode(), seal.mark("mask", name)))
	return out


## Whether `hidden` has the shape `hide` gives.
static func is_hidden(hidden: Variant) -> bool:
	return hidden is PackedByteArray and hidden.size() % EACH == 0 and hidden.size() <= MOST * EACH


## The keys of `hidden` whose hash begins with one of `names`.
static func find(seal: Seal, hidden: PackedByteArray, names: Array) -> Array[String]:
	var at := {}
	for i in range(0, hidden.size(), EACH):
		at[hidden.slice(i, i + Seal.TAG).hex_encode()] = i
	var out: Array[String] = []
	for name: String in names:
		var i: int = at.get(seal.mark("old", name).hex_encode(), -1)
		if i < 0:
			continue
		var key := _masked(hidden.slice(i + Seal.TAG, i + EACH), seal.mark("mask", name)).hex_encode()
		if key.sha256_text().left(NAMED) == name:
			out.append(key)
	return out


## Whether `key` has the shape of the keys servers gave (32 lowercase hex digits).
static func is_key(key: String) -> bool:
	return key.length() == 32 and key.is_valid_hex_number() and key == key.to_lower() and not key.begins_with("-") and not key.begins_with("+")


static func _masked(bytes: PackedByteArray, mask: PackedByteArray) -> PackedByteArray:
	var out := bytes.duplicate()
	for i in out.size():
		out[i] ^= mask[i]
	return out
