extends RefCounted
## The code of the player's character on this device (CharacterCode; docs/systems/network/identity.md): what they show and
## copy in «Код персонажа» (CodeWindow) and by whose key every server knows them. Kept in `user://player.code`, beside the
## device's own key pair (PlayerKey), which stays the device's: it seals the connection and names the maps kept here.
##
## The code is a secret: it goes nowhere but the player's own screen, their clipboard and their own file of saves
## (SavesFile), never into the journal, a report or a server.
##
## `change` gives the character a new code. The old one signs that the new one follows it (`moves`), so a server that
## knows the character by the old one lets it go on by the new, and the old one comes in there no more. `take` goes
## on as the character of another code; the one of before is set aside with its device's key, and `go_back` returns
## to it.

const CharacterCode := preload("res://src/shared/net/character_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## Codes given up that are still told to servers, and characters set aside, kept at most.
const MOVES := 16
const ASIDE := 16

## The file; a test points it elsewhere.
static var path := "user://player.code"
## What the file holds: {"code", "entered" (it came from another device), "moves": [[the half of before, the one that follows it, its signature], in base64, the
## oldest first], "aside": [{"code", "moves", "key" (the device's key pair then, PEM), "name", "until" (unix seconds)}, the
## last one last]}. {} before it is read.
static var _kept := {}
static var _read_from := ""
## The key pair of the code, worked out once.
static var _key: CryptoKey
static var _key_of := ""


## The code of the player's character, "" while this device has none.
static func known() -> String:
	return str(_all().get("code", ""))


## The code of the player's character, made when there is none yet.
static func mine() -> String:
	if known() == "":
		_all().code = CharacterCode.make()
		_write()
		Journal.info("net", "this device's character got its code")
	return known()


## The key pair of the player's code.
static func key() -> CryptoKey:
	var code := mine()
	if _key == null or _key_of != code:
		_key = CharacterCode.key_of(code)
		_key_of = code
	return _key


## Whether the code took the place of another one (change).
static func changed() -> bool:
	return not _all().get("moves", []).is_empty()


## The characters set aside on this device, the last one first: {"name": what the player was called, "until": when,
## unix seconds} each.
static func aside() -> Array:
	var out: Array = _all().get("aside", []).map(func(a: Dictionary) -> Dictionary: return {"name": str(a.get("name", "")), "until": int(a.get("until", 0))})
	out.reverse()
	return out


## The names of the recent servers that have not met the player by this code yet: it works there once they have come in with
## it. None for a code entered here: it was met wherever its character played.
static func not_met() -> PackedStringArray:
	var out := PackedStringArray()
	if known() == "" or _all().get("entered", false):
		return out
	for r: Dictionary in ServerList.not_met(CharacterCode.name_of(CharacterCode.public_of(key()))):
		out.append(r.title if r.title != "" else r.url.get_slice("://", 1))
	return out


## A new code for the same character: whoever knew the old one has nothing any more, on every server the player has come
## to with the new one.
static func change() -> void:
	var old := key()
	var code := CharacterCode.make()
	var follows := CharacterCode.public_of(CharacterCode.key_of(code))
	var half := CharacterCode.public_of(old)
	var moves: Array = _all().get("moves", [])
	moves.append([Marshalls.raw_to_base64(half), Marshalls.raw_to_base64(follows),
		Marshalls.raw_to_base64(CharacterCode.sign(old, moved(half, follows)))])
	_all().moves = moves.slice(-MOVES)
	_all().code = code
	_all().erase("entered")
	_write()
	Journal.info("net", "this device's character got a new code")


## What the key of `half` signs to say that the one of `follows` comes after it.
static func moved(half: PackedByteArray, follows: PackedByteArray) -> PackedByteArray:
	return "moved".to_ascii_buffer() + half + follows


## Goes on as the character of `code` (CharacterCode.read); the one of this device, called `name`, is set aside. False when
## it is that one already.
static func take(code: String, name: String) -> bool:
	if code == "" or code == known():
		return false
	var was := _all().duplicate(true)
	var list: Array = was.get("aside", [])
	# One that was here before under this very code goes on as it was.
	for i in list.size():
		if list[i].get("code") == code:
			return _go_on(i, name)
	was.erase("aside")
	_set_aside(list, was, name)
	_kept = {"code": code, "entered": true, "aside": list}
	PlayerKey.put("")
	_write()
	Journal.info("net", "another character's code was entered on this device")
	return true


## Goes on as the character set aside `i`-th (as `aside` lists them); this one, called `name`, is set aside.
static func go_back(i: int, name: String) -> bool:
	var list: Array = _all().get("aside", [])
	return i >= 0 and i < list.size() and _go_on(list.size() - 1 - i, name)


static func _go_on(at: int, name: String) -> bool:
	var now := _all().duplicate(true)
	var list: Array = now.get("aside", [])
	var next: Dictionary = list[at]
	list.remove_at(at)
	now.erase("aside")
	_set_aside(list, now, name)
	PlayerKey.put(str(next.get("key", "")))
	for part: String in ["key", "name", "until"]:
		next.erase(part)
	next.aside = list
	_kept = next
	_write()
	Journal.info("net", "a character of before goes on on this device")
	return true


## Puts the character `was` ({"code", "moves"}) with the device's key at the end of `list`; one that never was (a device
## with neither code nor key) is not kept.
static func _set_aside(list: Array, was: Dictionary, name: String) -> void:
	var pair := PlayerKey.known()
	if str(was.get("code", "")) == "":
		if pair == null:
			return
		# Known to servers by the device's key alone: it comes back to them with a code.
		was.code = CharacterCode.make()
	was.merge({"key": pair.save_to_string() if pair != null else "", "name": name, "until": int(Time.get_unix_time_from_system())}, true)
	list.append(was)
	while list.size() > ASIDE:
		list.pop_front()


static func _all() -> Dictionary:
	if _read_from != path:
		_read_from = path
		_kept = {}
		if FileAccess.file_exists(path):
			var json := JSON.new()
			var good := json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary
			if good and CharacterCode.read(str(json.data.get("code", ""))) != "":
				_kept = json.data
			else:
				Journal.error("net", "this device's code cannot be read: it is put aside as %s.bad and a new one is made" % path.get_file())
				DirAccess.rename_absolute(path, path + ".bad")
	return _kept


## Written beside its place and moved there; only the player reads it.
static func _write() -> void:
	var ok := WorldStore.write_text_beside(path, JSON.stringify(_kept))
	if ok:
		FileAccess.set_unix_permissions(path + ".tmp", FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		ok = DirAccess.rename_absolute(path + ".tmp", path) == OK
	if not ok:
		Journal.error("net", "this device's code could not be written: servers will take the player for a new one after a restart")
