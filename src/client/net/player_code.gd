extends RefCounted
## The code of the player's character on this device (CharacterCode; docs/systems/network/identity.md): what they show and
## copy in «Код персонажа» (CodeWindow) and by whose key every server knows them. Kept in `user://player.code`, beside the
## device's own key pair (PlayerKey), which stays the device's whoever plays on it: it seals the connection and names the
## maps kept here. The device's own character is the one servers knew by that pair before there were codes: its first code is
## worked out of the pair (CharacterCode.of_device), so a file of saves of those days brings the same character back.
##
## The code is a secret: it goes nowhere but the player's own screen, their clipboard and their own file of saves
## (SavesFile), never into the journal, a report or a server.
##
## `change` gives the character a new code. The old one signs that the new one follows it (`moves`), so a server that
## knows the character by the old one lets them go on by the new, and the old one comes in there no more. `take` goes
## on as the character of another code; the one of before is set aside with the device's key pair of then, and `go_back`
## returns to it.

const CharacterCode := preload("res://src/shared/net/character_code.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## Characters set aside, kept at most.
const ASIDE := 16
## Days after a code was entered here that a server which has not met its character is asked to say so before it makes a new
## one (Protocol.WHY_NEW): it may know them by the other device's key alone.
const ASKS_DAYS := 30
## What the character a file of saves brings (of_file) is to this device (meets): the first one here; the one that is here, or
## that was before its code was changed here; the one that is here, its code changed since on the device of the file; another.
const FIRST := "first"
const SAME := "same"
const LATER := "later"
const OTHER := "other"

## What the file (`path`) holds: {"code", "entered" (when it was typed in here, unix seconds; none for this device's own character),
## "moves" (the codes given up for it: [public half, signature] each, in base64, the oldest first, CharacterCode.show),
## "aside": [{"code", "entered", "moves", "key" (the device's key pair then, PEM), "name", "until" (unix seconds)}, the
## last one last]}. {} before it is read.
static var _kept := {}
static var _read_from := ""
## The key pair of the code, worked out once.
static var _key: CryptoKey
static var _key_of := ""


## The file, beside the device's key pair (a test points both elsewhere by PlayerKey.path).
static func path() -> String:
	return PlayerKey.path.get_basename() + ".code"


## Forgets what was read of this device's files, the key pair's too: they were wiped (Settings.wipe_all) or others stand in
## their place (SavesFile).
static func forget() -> void:
	PlayerKey.forget()
	_read_from = ""


## The code of the player's character, "" while this device has none.
static func known() -> String:
	return str(_all().get("code", ""))


## The code of the player's character, worked out of the device's key pair when there is none yet; "" while a browser is
## making the pair (PlayerKey.mine: ask again the next frame).
static func mine() -> String:
	if known() == "":
		var pair := PlayerKey.mine()
		if pair == null:
			return ""
		_all().code = CharacterCode.of_device(pair)
		_write()
		Journal.info("net", "this device's character got its code")
	return known()


## The key pair of the player's code, null while there is none (mine).
static func key() -> CryptoKey:
	var code := mine()
	if code != "" and (_key == null or _key_of != code):
		_key = CharacterCode.key_of(code)
		_key_of = code
	return _key if code != "" else null


## Who the player of this device is to servers (Account.key): by their code, then by those given up for it, the last one
## first. [] while the device has neither a code nor a key pair to work one out of.
static func names() -> Array[String]:
	var out: Array[String] = []
	if known() == "" and PlayerKey.known() == null:
		return out
	out.append(Seal.KEPT + CharacterCode.name_of(CharacterCode.public_of(key())))
	var old := moves()
	old.reverse()
	for m: Array in old:
		out.append(Seal.KEPT + CharacterCode.name_of(m[0]))
	return out


## What a server is told of the character (Socket.hello).
static func who() -> Dictionary:
	return {"key": key(), "moves": moves(), "entered": entered(),
		"asks": entered() and Time.get_unix_time_from_system() - float(_all().entered) < ASKS_DAYS * 86400.0}


## Whether `code` is one the player gave up (change).
static func given_up(code: String) -> bool:
	return changed() and Seal.KEPT + CharacterCode.name_of(CharacterCode.public_of(CharacterCode.key_of(code))) in names().slice(1)


## The codes given up for the player's one, as a server is told them (CharacterCode.show).
static func moves() -> Array:
	return _raw(_all().get("moves", []))


## The moves of the file, `kept`, as a server is told them.
static func _raw(kept: Array) -> Array:
	return kept.map(func(m: Array) -> Array: return [Marshalls.base64_to_raw(m[0]), Marshalls.base64_to_raw(m[1])])


## Whether the player's character came here by its code: it is not the device's own.
static func entered() -> bool:
	return _all().has("entered")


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
## it. None for a code entered here and not changed since: it was met wherever its character played.
static func not_met() -> PackedStringArray:
	var out := PackedStringArray()
	if known() == "" or entered() and not changed():
		return out
	for r: Dictionary in ServerList.not_met(CharacterCode.name_of(CharacterCode.public_of(key()))):
		out.append(r.title if r.title != "" else r.url.get_slice("://", 1))
	return out


## A new code for the same character: whoever knew the old one has nothing any more, on every server the player has come
## to with the new one.
static func change() -> void:
	var old := key()
	if old == null:
		return
	var code := CharacterCode.make()
	var half := CharacterCode.public_of(old)
	var says := CharacterCode.sign_words(old, CharacterCode.moved(half, CharacterCode.public_of(CharacterCode.key_of(code))))
	var list: Array = _all().get("moves", [])
	list.append([Marshalls.raw_to_base64(half), Marshalls.raw_to_base64(says)])
	_all().moves = list.slice(-CharacterCode.MOVES)
	_all().code = code
	_write()
	Journal.info("net", "this device's character got a new code")


## Goes on as the character of `code` (CharacterCode.read); the one of this device, called `name`, is set aside. False when
## it is that one already.
static func take(code: String, name: String) -> bool:
	if code == "" or code == known() or known() == "" and PlayerKey.known() != null and code == mine():
		return false
	var was := _all().duplicate(true)
	var list: Array = was.get("aside", [])
	# One that was here before under this very code goes on as it was.
	for i in list.size():
		if list[i].get("code") == code:
			return _go_on(i, name)
	was.erase("aside")
	_set_aside(list, was, name)
	_kept = {"code": code, "entered": int(Time.get_unix_time_from_system()), "aside": list}
	_write()
	Journal.info("net", "another character's code was entered on this device")
	return true


## Goes on as the character set aside `i`-th (as `aside` lists them); this one, called `name`, is set aside.
static func go_back(i: int, name: String) -> bool:
	var list: Array = _all().get("aside", [])
	return i >= 0 and i < list.size() and _go_on(list.size() - 1 - i, name)


## The character a file of saves brings (SavesFile), as `aside` keeps one, but with the characters set aside there: `pair` is the
## text of its key pair's file (PlayerKey), `code` that of this one (`path`), "" when the file has none: a game of before
## protocol 32 wrote the pair alone. {} when it brings none.
static func of_file(pair: String, code: String) -> Dictionary:
	var key := PlayerKey.of_text(pair)
	var json := JSON.new()
	var out: Dictionary = json.data if code != "" and json.parse(code) == OK and _is_kept(json.data) else {}
	if out.is_empty() and key != null:
		out = {"code": CharacterCode.of_device(key)}
	elif key == null and not out.is_empty() and not out.has("entered"):
		# The pair it is worked out of is not there: here it is one of another device.
		out.entered = int(Time.get_unix_time_from_system())
	if not out.is_empty():
		out.key = key.save_to_string() if key != null else ""
	return out


## What the character `theirs` (of_file) is to this device: FIRST, SAME, LATER or OTHER, "" for {}. A file cannot say that its
## character is the one here by a new code: the code of here must have signed it (CharacterCode.before).
static func meets(theirs: Dictionary) -> String:
	if theirs.is_empty():
		return ""
	if known() == "" and PlayerKey.known() == null:
		return FIRST
	var code := mine()
	if theirs.code == code or given_up(theirs.code):
		return SAME
	var mine_name := CharacterCode.name_of(CharacterCode.public_of(key()))
	var shown := [CharacterCode.public_of(CharacterCode.key_of(theirs.code)), PackedByteArray(), _raw(theirs.get("moves", []))]
	return LATER if not CharacterCode.before(shown, func(name: String) -> bool: return name == mine_name).is_empty() else OTHER


## Takes in the character `theirs` (of_file), called `their_name` there: with `plays` it goes on here and this device's, called
## `name`, is set aside, else the other way round. The device's key pair goes with the character it came with. One that is
## here already takes no place of its own; its newer code is this device's from now on (LATER).
static func bring(theirs: Dictionary, plays: bool, their_name: String, name: String) -> void:
	var is_what := meets(theirs)
	if is_what in ["", SAME]:
		return
	var now := _all().duplicate(true)
	if is_what == LATER:
		now.code = theirs.code
		now.moves = theirs.moves
		_kept = now
		_write()
		Journal.info("net", "this device's character has the new code of the file taken in")
		return
	var next := theirs.duplicate(true)
	var list: Array = now.get("aside", []).filter(func(a: Dictionary) -> bool: return a.code != next.code)
	var here := list.map(func(a: Dictionary) -> String: return a.code) + [next.code, now.get("code", "")]
	# Those set aside there wait here too, before the ones of this device.
	list = next.get("aside", []).filter(func(a: Dictionary) -> bool: return not a.code in here) + list
	next.erase("aside")
	now.erase("aside")
	if plays:
		_set_aside(list, now, name)
		if next.key != "":
			PlayerKey.put(next.key)
		next.erase("key")
		_kept = next
	else:
		next.merge({"name": their_name, "until": int(Time.get_unix_time_from_system())}, true)
		_append(list, next)
		_kept = now
	_kept.aside = list
	_write()
	Journal.info("net", "the character of the file taken in %s" % ("goes on on this device" if plays else "is set aside"))


static func _go_on(at: int, name: String) -> bool:
	var now := _all().duplicate(true)
	var list: Array = now.get("aside", [])
	var next: Dictionary = list[at]
	list.remove_at(at)
	now.erase("aside")
	_set_aside(list, now, name)
	if str(next.get("key", "")) != "":
		PlayerKey.put(next.key)
	for part: String in ["key", "name", "until"]:
		next.erase(part)
	next.aside = list
	_kept = next
	_write()
	Journal.info("net", "a character of before goes on on this device")
	return true


## Puts the character `was` ({"code", "entered", "moves"}) with the device's key pair at the end of `list`; one that never was
## (a device with neither code nor pair) is not kept.
static func _set_aside(list: Array, was: Dictionary, name: String) -> void:
	var pair := PlayerKey.known()
	if str(was.get("code", "")) == "":
		if pair == null:
			return
		# Known to servers by the device's key alone: it comes back to them with its code.
		was.code = CharacterCode.of_device(pair)
	was.merge({"key": pair.save_to_string() if pair != null else "", "name": name, "until": int(Time.get_unix_time_from_system())}, true)
	_append(list, was)


## Puts character `a` at the end of `list`, which holds ASIDE of them: the first one entered here goes, for its code is known
## elsewhere, one of a device's own only when there is no other.
static func _append(list: Array, a: Dictionary) -> void:
	list.append(a)
	while list.size() > ASIDE:
		list.remove_at(maxi(0, list.find_custom(func(one: Dictionary) -> bool: return one.has("entered"))))


static func _all() -> Dictionary:
	var from := path()
	if _read_from != from:
		_read_from = from
		_kept = {}
		if FileAccess.file_exists(from):
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(from)) == OK and _is_kept(json.data):
				_kept = json.data
			else:
				Journal.error("net", "this device's code cannot be read: it is put aside as %s.bad" % from.get_file())
				DirAccess.rename_absolute(from, from + ".bad")
	return _kept


## Whether `d` has the shape the file has.
static func _is_kept(d: Variant) -> bool:
	if not d is Dictionary or not d.get("code") is String or not CharacterCode.is_code(d.code) \
			or not d.get("moves", []) is Array or not d.get("aside", []) is Array or not d.get("key", "") is String \
			or not typeof(d.get("entered", 0)) in [TYPE_INT, TYPE_FLOAT] or not typeof(d.get("until", 0)) in [TYPE_INT, TYPE_FLOAT]:
		return false
	return d.get("moves", []).all(func(m: Variant) -> bool: return m is Array and m.size() == 2 and m[0] is String and m[1] is String) \
		and CharacterCode.are_moves(_raw(d.get("moves", []))) \
		and d.get("aside", []).all(func(a: Variant) -> bool: return a is Dictionary and not a.has("aside") and _is_kept(a))


## Written beside its place and moved there; only the player reads it.
static func _write() -> void:
	var to := path()
	var ok := WorldStore.write_text_beside(to, JSON.stringify(_kept))
	if ok:
		FileAccess.set_unix_permissions(to + ".tmp", FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		ok = DirAccess.rename_absolute(to + ".tmp", to) == OK
	if not ok:
		Journal.error("net", "this device's code could not be written: servers will take the player for a new one after a restart")
