extends "res://tests/unit/test_case.gd"
## The code of a character (docs/systems/network/identity.md): how it is written, read and made a key of (CharacterCode),
## what a server is shown of it, and what this device keeps of it (PlayerCode). What the server does with it is in
## security_test, the whole join over sockets in server_test.

const Seal := preload("res://src/shared/net/seal.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Connection := preload("res://src/client/net/connection.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const OldSaves := preload("res://src/client/old_saves.gd")

## A code, and who its character is to every server: players hold such codes on paper, so this never changes.
const CODE := "C70H9F4KXWR2M5T5"
const NAME := "74b410bc46a076f1f100a68efac69e63f87671e5f958cc799da18016286e07f5"
## A device's key pair of a file of saves of before the codes (a small one, for the test alone), and its first code: as little.
const PAIR := "MIICWwIBAAKBgQCt3krCc8JFwdOR8XCmIS1ZucEYKSnhp6dWajH29eQdunUIfQCG5LaOxq7dipH70FYoyDgAqFYZQ9Zb4Omk8N9g49lkDVqiRllQfZmAI6bB/WNVEEsK9gDYcdpq7E0/7Azuwi/gWzh/E46RAZgDwBCxpzJEICYbmftXdF2KHJk76wIDAQABAoGAA71Hq1X1BC4OgFGKhDArewYJNp1QBsfly/B9wZt5PAByGuwhUkVh/cEdKqubxygsajUgKzdznph8aD52l/MMQs6J/X8e63iLb0iHj+Xe+F3RP9R+8RJEPPg2+KnOTHTDXtGjE+UGg00bEbcVdix6IDMQCpPogQBng18+xbz4tlUCQQDydoIP6lMxSQn0wg2cGnQFo2i0l8huF07d8I42pIZlgcr6DxhGHnCvxKcdM5+eQELRSUowWfCp9uFoQnitCavvAkEAt5NevvmZvInnjSNJ8tJHGshAUKmfHyY/e8Smt3tz3HvHD527zdS1AkehZWeF1ai3RQVIxV+SkjSh3NtpY33jxQJAP6USAQF+cvp8LY5eqjJbcDtzuav6BcQChMmnWvqW+MA4OqmJsqY86DaTs1ugs5aks3Esk0KYpNTUWFzSdoGKawJANTCpGjKeHefjRJy993KAEb2GDRkottDRQh5XpABMMM1YfyjX2qrQC6oPlJ8rQx4QhBok3LN1d5FyeNjGL4KxdQJAU3+7Rq6H9OJHqR5eV/Rq4+T40CESiOi6p/l0J85r0JndR3q9yccX2kcL8kpfiTcUHTCw3kS1muTV7kF3aIaqSA=="
const PAIR_CODE := "Y4KXYFYMXHFR2CM8"

const FILE := "user://test_code_player.key"


## Stands for the socket: keeps what the game says of the character who comes in.
class Told extends "res://src/client/net/socket.gd":
	var who := {}
	var old: Array[String] = []

	func hello(_k: CryptoKey, _name: String, _password := "", _mods := "", _looks := {}, old_: Array[String] = [], who_ := {}) -> Connection.Reply:
		who = who_
		old = old_
		return Connection.Reply.new()


func run() -> void:
	_test_written()
	_test_mistakes()
	_test_key()
	_test_shown_to_a_server()
	_test_moves()
	var was := [PlayerKey.path, ServerList.path]
	PlayerKey.path = FILE
	ServerList.path = "user://test_code_servers.cfg"
	var from := Time.get_ticks_msec()
	_new_device()
	_test_first_code()
	_test_change()
	_test_take()
	_test_aside()
	_test_several()
	_test_met()
	_test_joining()
	_test_spoiled_file()
	_test_file_of_saves()
	_test_unsaid(from)
	_new_device()
	DirAccess.remove_absolute(ServerList.path)
	PlayerKey.path = was[0]
	ServerList.path = was[1]
	PlayerCode.forget()


## A code is sixteen symbols nobody mistakes for another, and is read back however it was typed.
func _test_written() -> void:
	var codes := {}
	for i in 200:
		var code := CharacterCode.make()
		codes[code] = true
		if code.length() != CharacterCode.LENGTH or CharacterCode.read(code) != code or CharacterCode.read(CharacterCode.shown(code)) != code:
			_check(false, "a new code is read back: %s" % code)
			return
	_check(codes.size() == 200, "each new code is another")
	_check(CharacterCode.shown(CODE) == "C70H-9F4K-XWR2-M5T5", "it is shown in groups")
	for typed: String in ["c70h-9f4k-xwr2-m5t5", " C70H 9F4K XWR2 M5T5\n", "C7OH—9F4K_XWR2.MST5", "С70Н9F4КХWR2М5Т5", "с7он 9f4к хwr2 м5т5"]:
		_check(CharacterCode.read(typed) == CODE, "read as it was meant: %s" % typed.strip_edges())
	for like: String in CharacterCode.ALIKE:
		if not CharacterCode.ALIKE[like] in CharacterCode.SYMBOLS or like in CharacterCode.SYMBOLS:
			_check(false, "%s stands for a symbol of codes and is none" % like)


## One symbol wrong, or two in each other's place, is no code; nor is a longer or a shorter one, or another sign.
func _test_mistakes() -> void:
	var taken: Array[String] = []
	for at in CharacterCode.LENGTH:
		for s in CharacterCode.SYMBOLS:
			if s != CODE[at]:
				taken.append(CharacterCode.read(CODE.left(at) + s + CODE.substr(at + 1)))
		for other in range(at + 1, CharacterCode.LENGTH):
			if CODE[at] != CODE[other]:
				var swapped := CODE.left(at) + CODE[other] + CODE.substr(at + 1, other - at - 1) + CODE[at] + CODE.substr(other + 1)
				taken.append(CharacterCode.read(swapped))
	_check(taken.size() > 400 and taken.all(func(c: String) -> bool: return c == ""), "no mistake of one symbol or of two swapped is taken for a code")
	for text: String in ["", "-", CODE.left(15), CODE + "0", CODE + CODE, "*70H9F4KXWR2M5T5", "Ы70H9F4KXWR2M5T5", "0".repeat(17)]:
		_check(CharacterCode.read(text) == "" and CharacterCode.key_of(text) == null, "no code: %s" % text)


## A code makes the same key on every device and in every version of the game: these two never change, or players lose the
## characters whose codes they wrote down, and those of the files of saves they kept.
func _test_key() -> void:
	var key := CharacterCode.key_of(CODE)
	var half := CharacterCode.public_of(key)
	_check(CharacterCode.is_public(half) and CharacterCode.name_of(half) == NAME, "a code is one character for good: %s" % CharacterCode.name_of(half))
	_check(CharacterCode.public_of(CharacterCode.key_of(CODE)) == half and CharacterCode.public_of(CharacterCode.key_of(CharacterCode.make())) != half,
		"the same key each time, another code's another")
	var pair := CryptoKey.new()
	_check(pair.load_from_string("-----BEGIN RSA PRIVATE KEY-----\n%s\n-----END RSA PRIVATE KEY-----\n" % PAIR) == OK
		and CharacterCode.of_device(pair) == PAIR_CODE, "a device's key pair has one first code for good: %s" % CharacterCode.of_device(pair))
	_check(CharacterCode.public_of(pair).is_empty(), "a device's pair is no key of a code")
	for v: Variant in [null, "x".repeat(CharacterCode.PUBLIC), PackedByteArray(), half.slice(1), half + PackedByteArray([1]), Seal.random(CharacterCode.PUBLIC - 1)]:
		_check(not CharacterCode.is_public(v), "what is no public half is not taken for one: %s" % str(v).left(40))


## The two ends of a connection.
func _ends() -> Array[Seal]:
	var secret := Seal.random(Seal.SECRET)
	return [Seal.new(secret, "hello".to_utf8_buffer(), false), Seal.new(secret, "hello".to_utf8_buffer(), true)]


## Who holds a code shows it to the server of this connection alone; another's public half is no use to anybody.
func _test_shown_to_a_server() -> void:
	var key := CharacterCode.key_of(CODE)
	var e := _ends()
	var shown := CharacterCode.show(e[0], key)
	_check(CharacterCode.is_shown(shown) and CharacterCode.holds(e[1], shown), "who holds the code is known by it")
	_check(not CharacterCode.holds(_ends()[1], shown), "what was shown to one server is worth nothing at another")
	var other := CharacterCode.show(e[0], CharacterCode.key_of(CharacterCode.make()))
	_check(not CharacterCode.holds(e[1], [shown[0], other[1], [], false, false]), "nor does another's code show this one")
	var junk := PackedByteArray([4]) + Seal.random(CharacterCode.PUBLIC - 1)
	_check(CharacterCode.is_shown([junk, shown[1], [], false, false]) and not CharacterCode.holds(e[1], [junk, shown[1], [], false, false]),
		"a point off the curve is nobody")
	var secret := CODE.to_ascii_buffer().hex_encode()
	_check(not var_to_bytes(shown).hex_encode().contains(secret), "the code is not in what is told")
	var many := []
	for i in CharacterCode.MOVES + 1:
		many.append([shown[0], shown[1]])
	for v: Variant in [null, [], shown.slice(0, 4), shown + [true], [shown[0], shown[1], {}, false, false], [shown[0], PackedByteArray(), [], false, false],
			[shown[0], Seal.random(CharacterCode.SIGNATURE + 1), [], false, false], [shown[0].slice(1), shown[1], [], false, false],
			[shown[0], shown[1], [[shown[0]]], false, false], [shown[0], shown[1], [[shown[0], "x"]], false, false],
			[shown[0], shown[1], many, false, false], [shown[0], shown[1], [], 0, false], [shown[0], shown[1], [], false, null]]:
		_check(not CharacterCode.is_shown(v), "what has another shape is not looked into: %s" % str(v).left(60))


## Codes given up lead back from the last one as far as each says that the next follows it.
func _test_moves() -> void:
	var keys: Array[CryptoKey] = []
	for i in 4:
		keys.append(CharacterCode.key_of(CharacterCode.make()))
	var halves := keys.map(CharacterCode.public_of)
	var names := halves.map(CharacterCode.name_of)
	var moves := []
	for i in 3:
		moves.append([halves[i], CharacterCode.sign_words(keys[i], CharacterCode.moved(halves[i], halves[i + 1]))])
	var seal := _ends()[0]
	var shown := CharacterCode.show(seal, keys[3], moves)
	var all := func(_name: String) -> bool: return true
	_check(Array(CharacterCode.before(shown, all)) == [names[2], names[1], names[0]], "a server that knows them all finds all, the last one first")
	_check(Array(CharacterCode.before(shown, func(n: String) -> bool: return n == names[0])) == [names[0]], "one that knows the first alone finds it")
	_check(CharacterCode.before(shown, func(_n: String) -> bool: return false).is_empty(), "one that knows none finds none")
	# A stranger's code put at the end of the chain, a link left out, one signed by another.
	var thief := CharacterCode.show(seal, CharacterCode.key_of(CODE), moves)
	_check(CharacterCode.before(thief, all).is_empty(), "the codes of another character lead to no stranger's")
	_check(CharacterCode.before(CharacterCode.show(seal, keys[3], [moves[0], moves[1]]), all).is_empty(), "nor does a chain with its last link gone")
	_check(Array(CharacterCode.before(CharacterCode.show(seal, keys[3], [moves[0], moves[2]]), all)) == [names[2]], "one missing in the middle ends it there")
	var forged := moves.duplicate(true)
	forged[1][1] = CharacterCode.sign_words(keys[3], CharacterCode.moved(halves[1], halves[2]))
	_check(Array(CharacterCode.before(CharacterCode.show(seal, keys[3], forged), all)) == [names[2]], "and so does one signed by another")
	var long := []
	for i in 40:
		long.append(moves[i % 3])
	_check(CharacterCode.show(seal, keys[3], long)[2].size() == CharacterCode.MOVES, "no more than MOVES are told")


## This device never had the game.
func _new_device() -> void:
	for f: String in [PlayerKey.path, PlayerCode.path(), PlayerCode.path() + ".bad"]:
		DirAccess.remove_absolute(f)
	PlayerCode.forget()


## The device's own character: its code comes of the key pair, whatever becomes of the code's file.
func _test_first_code() -> void:
	_check(PlayerCode.path() == "user://test_code_player.code", "the code lies beside the key pair: %s" % PlayerCode.path())
	_check(PlayerCode.known() == "" and PlayerCode.names().is_empty() and not PlayerCode.entered() and not PlayerCode.changed()
		and PlayerCode.aside().is_empty(), "a new device has no code, and asking makes none")
	_check(not FileAccess.file_exists(PlayerKey.path) and not FileAccess.file_exists(PlayerCode.path()), "nor a file")
	var code := PlayerCode.mine()
	_check(code != "" and code == CharacterCode.of_device(PlayerKey.known()) and PlayerCode.known() == code, "the first one is worked out of the device's key pair")
	if OS.has_feature("linux"):
		_check(FileAccess.get_unix_permissions(PlayerCode.path()) == FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER,
			"its file is for its owner alone to read: %o" % FileAccess.get_unix_permissions(PlayerCode.path()))
	var name := Seal.KEPT + CharacterCode.name_of(CharacterCode.public_of(CharacterCode.key_of(code)))
	_check(Array(PlayerCode.names()) == [name] and PlayerCode.who().entered == false and PlayerCode.who().asks == false and PlayerCode.who().moves.is_empty(),
		"servers know the player by it alone")
	PlayerCode.forget()
	_check(PlayerCode.mine() == code, "after the game started again it is the same")
	DirAccess.remove_absolute(PlayerCode.path())
	PlayerCode.forget()
	_check(PlayerCode.known() == "" and Array(PlayerCode.names()) == [name] and PlayerCode.known() == code, "and with the code's file gone too")


## A new code: the old one says that this one follows it, and is not the player's any more.
func _test_change() -> void:
	var first := PlayerCode.mine()
	var name: String = PlayerCode.names()[0]
	PlayerCode.change()
	var second := PlayerCode.known()
	_check(second != first and CharacterCode.read(second) == second and PlayerCode.changed() and not PlayerCode.entered(), "a new code takes the place of the old one")
	PlayerCode.change()
	PlayerCode.forget()
	var names := PlayerCode.names()
	_check(names.size() == 3 and names[2] == name and PlayerCode.given_up(first) and PlayerCode.given_up(second) and not PlayerCode.given_up(PlayerCode.known())
		and not PlayerCode.given_up(CODE), "the codes given up are remembered, the last one first")
	var who := PlayerCode.who()
	var shown := CharacterCode.show(_ends()[0], who.key, who.moves, who.entered, who.asks)
	_check(CharacterCode.is_shown(shown) and Array(CharacterCode.before(shown, func(_n: String) -> bool: return true)).map(func(n: String) -> String: return Seal.KEPT + n)
		== Array(names.slice(1)), "a server is led by them to the character of before")
	for i in CharacterCode.MOVES + 2:
		PlayerCode.change()
	_check(PlayerCode.moves().size() == CharacterCode.MOVES and PlayerCode.names().size() == CharacterCode.MOVES + 1, "no more than MOVES of them are kept")


## Another character's code entered here: the player is that one on servers, this device's own waits aside.
func _test_take() -> void:
	_new_device()
	var own := PlayerCode.mine()
	var pair := Seal.public_of(PlayerKey.known())
	_check(not PlayerCode.take("", "") and not PlayerCode.take(own, "Аня") and PlayerCode.aside().is_empty(), "one's own code changes nothing")
	_check(PlayerCode.take(CODE, "Аня") and PlayerCode.known() == CODE and PlayerCode.entered() and not PlayerCode.changed()
		and Array(PlayerCode.names()) == [Seal.KEPT + NAME], "the player goes on as the character of the code")
	_check(Seal.public_of(PlayerKey.known()) == pair, "the device stays the same one: its maps are named by its pair")
	_check(PlayerCode.who().entered and PlayerCode.who().asks, "a server is told that the device was another character's, and to ask if it does not know this one")
	var list := PlayerCode.aside()
	_check(list.size() == 1 and list[0].name == "Аня" and absf(list[0].until - Time.get_unix_time_from_system()) < 60.0, "the one of before is set aside by its name: %s" % [list])
	PlayerCode._all().entered = int(Time.get_unix_time_from_system() - (PlayerCode.ASKS_DAYS + 1) * 86400.0)
	_check(PlayerCode.who().entered and not PlayerCode.who().asks, "a month later it need not ask any more")
	PlayerCode.change()
	_check(PlayerCode.entered() and PlayerCode.changed() and PlayerCode.names()[1] == Seal.KEPT + NAME, "its code changes as any other")
	PlayerCode.forget()
	_check(PlayerCode.changed() and PlayerCode.aside().size() == 1, "all of it is in the file")
	var changed := PlayerCode.known()
	_check(PlayerCode.go_back(0, "Клиент") and PlayerCode.known() == own and not PlayerCode.entered() and not PlayerCode.changed(), "the one of before is brought back")
	_check(PlayerCode.aside().size() == 1 and PlayerCode.aside()[0].name == "Клиент" and PlayerCode.names().size() == 1, "and the other set aside in its turn")
	_check(PlayerCode.take(changed, "Аня") and PlayerCode.changed() and PlayerCode.entered() and PlayerCode.aside().size() == 1,
		"its code entered again, it goes on as it was, once in the list")
	_check(not PlayerCode.go_back(1, "") and not PlayerCode.go_back(-1, ""), "one that is not in the list is not brought back")


## The characters set aside keep the device's key pair of their days, and are no more than ASIDE.
func _test_aside() -> void:
	_new_device()
	# A device of before the codes: servers know it by its pair alone.
	var pair := PlayerKey.mine()
	_check(PlayerCode.known() == "" and PlayerCode.take(CODE, "") and PlayerCode._all().aside[0].code == CharacterCode.of_device(pair),
		"a character that never had a code is set aside with its first one")
	# The pair of another device came with its file of saves: what was set aside brings its own back.
	var other := Seal.make_key()
	PlayerKey.put(other.save_to_string())
	_check(PlayerCode.go_back(0, "") and Seal.public_of(PlayerKey.known()) == Seal.public_of(pair) and PlayerCode.mine() == CharacterCode.of_device(pair),
		"brought back, it has the pair it had")
	PlayerCode.forget()
	_check(Seal.public_of(PlayerKey.known()) == Seal.public_of(pair), "in the file too")
	PlayerKey.put("junk")
	_check(Seal.public_of(PlayerKey.known()) == Seal.public_of(pair), "what is no pair does not take its place")
	for i in PlayerCode.ASIDE + 3:
		PlayerCode.take(CharacterCode.make(), "%d" % i)
	var list := PlayerCode.aside()
	_check(list.size() == PlayerCode.ASIDE and list[0].name == "%d" % (PlayerCode.ASIDE + 2) and list[-1].name == "0" and list[-2].name == "4",
		"the last ones are kept, and the device's own, whose code may be known nowhere else: %s" % [list.map(func(a: Dictionary) -> String: return a.name)])
	_new_device()
	_check(PlayerCode.take(CODE, "") and PlayerCode.aside().is_empty() and PlayerCode.known() == CODE, "a device that was nobody sets nobody aside")


## Several characters on one device: each new one has a code, a name and looks of its own, comes back as it was, and what the
## device knows of the others tells whose a world is.
func _test_several() -> void:
	_new_device()
	DirAccess.remove_absolute(ServerList.path)
	_check(PlayerCode.add("Аня", {"hair": 1}) and PlayerCode.known() == "" and not PlayerCode.made() and ServerList.player_name() == "Аня"
		and ServerList.player_looks() == {"hair": 1}, "the first one on a device is its own")
	var own := PlayerCode.mine()
	var own_names := PlayerCode.names()
	_check(PlayerCode.others().is_empty(), "and the only one")
	_check(PlayerCode.add("Вова", {"hair": 2}) and PlayerCode.made() and PlayerCode.entered() and PlayerCode.known() != own
		and CharacterCode.is_code(PlayerCode.known()) and ServerList.player_name() == "Вова" and ServerList.player_looks() == {"hair": 2},
		"a new one has a code of its own")
	_check(PlayerCode.who().entered and not PlayerCode.who().asks, "no server is asked whether it knows one just made")
	var pair := Seal.KEPT + Seal.name_of(Seal.public_of(PlayerKey.known()))
	_check(PlayerCode.others() == [[own_names[0], pair, ""]], "the first one is known by its code and by the pair, and worlds of before the keys are its: %s" % [PlayerCode.others()])
	var second := PlayerCode.known()
	PlayerCode.change()
	PlayerCode.forget()
	var aside := PlayerCode.aside()
	_check(PlayerCode.made() and aside.size() == 1 and aside[0].name == "Аня" and aside[0].looks.hair == 1, "all of it is in the file: %s" % [aside])
	_check(PlayerCode.go_back(0, ServerList.player_name()) and PlayerCode.known() == own and ServerList.player_name() == "Аня"
		and ServerList.player_looks().hair == 1 and not PlayerCode.made(), "the first one is back with its name and looks")
	var theirs: Array = PlayerCode.others()[0]
	_check(theirs.size() == 2 and not "" in theirs and not pair in theirs
		and theirs[1] == Seal.KEPT + CharacterCode.name_of(CharacterCode.public_of(CharacterCode.key_of(second))), "the other is known by both its codes: %s" % [theirs])
	PlayerCode.remove(3)
	PlayerCode.remove(0)
	_check(PlayerCode.aside().is_empty() and PlayerCode.others() == [theirs], "one removed is gone, and its life in the worlds stays nobody else's")
	_check(not FileAccess.get_file_as_string(PlayerCode.path()).contains(second), "with its code")
	for i in PlayerCode.ASIDE:
		_check(PlayerCode.add("%d" % i, {}), "one more")
	_check(not PlayerCode.has_room() and not PlayerCode.add("more", {}) and ServerList.player_name() == "%d" % (PlayerCode.ASIDE - 1)
		and PlayerCode.others().size() == PlayerCode.ASIDE + 1, "no more than there is room for, and none is lost")
	# One who has a name alone so far: in a browser a world of one's own needs no key.
	_new_device()
	DirAccess.remove_absolute(ServerList.path)
	_check(not PlayerCode.somebody() and PlayerCode.add("Аня", {"hair": 1}) and PlayerCode.somebody() and PlayerKey.known() == null, "one with a name is somebody")
	_check(PlayerCode.add("Вова", {"hair": 2}) and PlayerCode.aside().size() == 1 and PlayerCode.aside()[0].name == "Аня" and "" in PlayerCode.others()[0],
		"and is set aside as any other, the worlds of no key theirs")
	_check(PlayerCode.go_back(0, "Вова") and ServerList.player_name() == "Аня" and not PlayerCode.entered() and CharacterCode.is_code(PlayerCode.known())
		and PlayerCode.names().size() == 1, "back, they are the device's own still, with a code by now")
	# The servers are each character's own.
	_new_device()
	DirAccess.remove_absolute(ServerList.path)
	PlayerCode.mine()
	ServerList.remember("ws://10.0.0.1:7777", "Дача")
	ServerList.set_met("ws://10.0.0.1:7777", PlayerCode.names()[0].trim_prefix(Seal.KEPT))
	PlayerCode.add("Вова", {})
	_check(PlayerCode.not_met().is_empty() and ServerList.met_by(PlayerCode.names()).is_empty(), "a server of the other one's is not one of a new character's")
	PlayerCode.change()
	_check(PlayerCode.not_met().is_empty(), "nor waits for its new code")
	ServerList.remember("ws://10.0.0.2:7777", "Сад")
	ServerList.set_met("ws://10.0.0.2:7777", PlayerCode.names()[0].trim_prefix(Seal.KEPT))
	PlayerCode.change()
	_check(Array(PlayerCode.not_met()) == ["Сад"] and ServerList.met_by(PlayerCode.names()).map(func(r: Dictionary) -> String: return r.title) == ["Сад"]
		and ServerList.met_by(PlayerCode.others()[0]).map(func(r: Dictionary) -> String: return r.title) == ["Дача"], "each has those that met it")
	# A file that says of a character that it is somebody else is not believed.
	var all: Dictionary = PlayerCode._all().duplicate(true)
	all.aside[0].keys = [Seal.KEPT + NAME]
	all.gone = [[Seal.KEPT + NAME]]
	var came := PlayerCode.of_file("", JSON.stringify(all))
	_check(not came.has("gone") and not came.aside[0].has("keys"), "who a character of a file is gets worked out here")


## The recent servers that have not met the player by this code.
func _test_met() -> void:
	_new_device()
	DirAccess.remove_absolute(ServerList.path)
	ServerList.remember("ws://10.0.0.1:7777", "Дача")
	ServerList.remember("wss://example.trycloudflare.com", "")
	_check(PlayerCode.not_met().is_empty(), "with no code there is nothing to tell")
	PlayerCode.mine()
	_check(Array(PlayerCode.not_met()).size() == 2 and "Дача" in PlayerCode.not_met() and "example.trycloudflare.com" in PlayerCode.not_met(),
		"servers of before the code have not met it: %s" % [PlayerCode.not_met()])
	var name := func() -> String: return PlayerCode.names()[0].trim_prefix(Seal.KEPT)
	ServerList.set_met("ws://10.0.0.1:7777", name.call())
	ServerList.set_met("ws://10.0.0.9:7777", name.call())
	_check(Array(PlayerCode.not_met()) == ["example.trycloudflare.com"], "one the player came to has: %s" % [PlayerCode.not_met()])
	PlayerCode.change()
	_check(PlayerCode.not_met().size() == 2, "a new code is new to all of them")
	ServerList.set_met("ws://10.0.0.1:7777", name.call())
	ServerList.forget("wss://example.trycloudflare.com")
	_check(PlayerCode.not_met().is_empty(), "one forgotten is not waited for")
	PlayerCode.take(CODE, "")
	_check(PlayerCode.not_met().is_empty(), "nor any for a character of another device: it was met where it played")
	PlayerCode.change()
	_check(Array(PlayerCode.not_met()) == ["Дача"], "until its code is changed here")
	var cfg := FileAccess.get_file_as_string(ServerList.path)
	_check(not cfg.contains(CODE) and not cfg.contains(PlayerCode.known()) and not cfg.contains(NAME), "the list of servers has neither a code nor a whole name in it")


## What the game tells a server of the character: the device's own goes with all it was known by, one whose code was
## entered here by the code alone, and a server that has not met that one is asked to say so, once.
func _test_joining() -> void:
	_new_device()
	DirAccess.remove_absolute(ServerList.path)
	var cfg := ConfigFile.new()
	var given := Seal.random(16).hex_encode()
	cfg.set_value("keys", "ws://10.0.0.1:7777", given)
	cfg.save(ServerList.path)
	var link := ServerLink.new(null)
	link.game = {"bot": null}
	link.join_url = "ws://10.0.0.1:7777"
	link.player_name = "Аня"
	_check(link.own_keys() == ["", Seal.KEPT + given.sha256_text()], "with neither code nor key pair a game names the old keys alone: %s" % [link.own_keys()])
	link.socket = Told.new()
	link._say_hello()
	var own := PlayerCode.known()
	var pair := Seal.KEPT + Seal.name_of(Seal.public_of(PlayerKey.known()))
	_check(own != "" and link.own_keys() == [PlayerCode.names()[0], pair, Seal.KEPT + given.sha256_text()], "the device's own goes by its code, the pair and the old keys")
	_check(not link.socket.who.entered and not link.socket.who.asks and link.socket.old == [given], "a server is told so")
	PlayerCode.take(CODE, "Аня")
	_check(link.own_keys() == [Seal.KEPT + NAME], "one whose code was entered here by the code alone: %s" % [link.own_keys()])
	link._say_hello()
	_check(link.socket.who.entered and link.socket.who.asks and link.socket.old.is_empty(), "and the server is asked whether it knows them")
	link._on_welcome({"ok": false, "why": Protocol.WHY_NEW})
	_check(link.join_error == "[character_is_new_here]", "one that does not says so")
	link._say_hello()
	_check(not link.socket.who.asks and link.socket.who.entered, "joined again it is not asked: the player begins anew there")
	link.join_url = "ws://10.0.0.2:7777"
	link._say_hello()
	var elsewhere: bool = link.socket.who.asks
	link.join_url = "ws://10.0.0.1:7777"
	PlayerCode.take(CharacterCode.make(), "Аня")
	link._say_hello()
	_check(elsewhere and link.socket.who.asks, "another server is, and that one about another character")
	link._on_welcome({"ok": false, "why": Protocol.WHY_CHANGED})
	_check(link.join_error == "[code_was_changed]", "a code given up is told of")
	ServerLink.new_allowed = ""


## A file that cannot be read is set aside, and the device's own character comes back with its first code.
func _test_spoiled_file() -> void:
	for bad: String in ["", "junk", "[]", "{}", '{"code": "C70H9F4KXWR2M5T4"}', '{"code": 5}', '{"code": "c70h-9f4k-xwr2-m5t5"}',
			'{"code": "%s", "moves": 5}' % CODE, '{"code": "%s", "moves": [["a"]]}' % CODE, '{"code": "%s", "moves": [["YWJj", "YWJj"]]}' % CODE,
			'{"code": "%s", "entered": {}}' % CODE, '{"code": "%s", "aside": [{"code": ""}]}' % CODE,
			'{"code": "%s", "aside": [{"code": "%s", "aside": []}]}' % [CODE, CODE]]:
		_new_device()
		var pair := PlayerKey.mine()
		var f := FileAccess.open(PlayerCode.path(), FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		_check(PlayerCode.known() == "" and PlayerCode.mine() == CharacterCode.of_device(pair) and FileAccess.get_file_as_string(PlayerCode.path() + ".bad") == bad,
			"a file that holds no code is set aside: %s" % bad.left(30))
	_new_device()
	PlayerCode.take(CODE, "Аня")
	PlayerCode.forget()
	_check(PlayerCode.known() == CODE and PlayerCode.entered(), "one that does is read")


## The file of saves (SavesFile) takes the character to another device: at once where the player has been on no server yet,
## after a question where another one plays; the other one waits aside, its list of servers and its maps with it. `top` holds
## a folder for each device's user://.
func _test_file_of_saves() -> void:
	var top := "user://test_code_file"
	OldSaves._remove(ProjectSettings.globalize_path(top))
	var was := [PlayerKey.path, ServerList.path]
	var on := func(device: String) -> void:
		DirAccess.make_dir_recursive_absolute(top.path_join(device))
		PlayerKey.path = top.path_join(device + "/player.key")
		ServerList.path = top.path_join(device + "/servers.cfg")
		PlayerCode.forget()
	var pack := func(device: String) -> String:
		var job := SavesFile.new()
		job.pack(top.path_join(device + ".zip"), top.path_join(device), "")
		while not job.step(1000):
			pass
		return top.path_join(device + ".zip")
	var take := func(zip: String, device: String) -> SavesFile:
		on.call(device)
		var job := SavesFile.new()
		_check(job.take(zip, top.path_join(device), ""), "the file is taken: %s" % job.out.error)
		while not job.step(1000):
			pass
		return job
	var pair := func() -> String: return Seal.name_of(Seal.public_of(PlayerKey.known()))
	var map := func(device: String, name: String) -> String: return top.path_join("%s/maps/%s/map/marks.json" % [device, name])
	# Аня's phone: she changed her code once, and was on a server.
	on.call("phone")
	PlayerCode.mine()
	PlayerCode.change()
	ServerList.remember("ws://10.0.0.1:7777", "Дача")
	ServerList.set_player_name("Аня")
	WorldStore.write_json_at(map.call("phone", "of_phone"), {"format": 1, "saved": 1000})
	var anya := PlayerCode.known()
	var phone: String = pair.call()
	var file: String = pack.call("phone")
	# A new device: she goes on there as she is.
	var job: SavesFile = take.call(file, "new")
	_check(not job.asks() and PlayerCode.known() == anya and PlayerCode.changed() and not PlayerCode.entered() and pair.call() == phone
		and PlayerCode.aside().is_empty() and ServerList.player_name() == "Аня", "a new device goes on as the character of the file, unasked")
	_check(FileAccess.file_exists(map.call("new", "of_phone")), "with the maps")
	PlayerCode.forget()
	_check(PlayerCode.known() == anya and pair.call() == phone, "it is in the files")
	# The code changed once more on the phone, and the file taken in again: the new code comes, the one given up does not.
	on.call("phone")
	PlayerCode.change()
	var newer := PlayerCode.known()
	var second: String = pack.call("phone")
	job = take.call(second, "new")
	_check(not job.asks() and PlayerCode.known() == newer and PlayerCode.moves().size() == 2 and PlayerCode.aside().is_empty() and pair.call() == phone,
		"the same character's newer code comes, unasked")
	job = take.call(file, "new")
	_check(not job.asks() and PlayerCode.known() == newer and PlayerCode.aside().is_empty(), "an older file does not bring back the code given up")
	# Вова's computer: another character, met by servers.
	for from_file: bool in [false, true]:
		var pc := "pc_%s" % from_file
		on.call(pc)
		var vova := PlayerCode.mine()
		var computer: String = pair.call()
		ServerList.remember("ws://10.0.0.2:7777", "Сад")
		ServerList.set_player_name("Вова")
		job = take.call(second, pc)
		_check(job.asks() and Array(job.called()) == ["Аня", "Вова"] and PlayerCode.known() == vova and pair.call() == computer
			and ServerList.player_name() == "Вова", "another character here: the player is asked, and nothing changes before the answer")
		job.settle(from_file)
		PlayerCode.forget()
		_check(PlayerCode.known() == (newer if from_file else vova) and pair.call() == (phone if from_file else computer)
			and ServerList.player_name() == ("Аня" if from_file else "Вова") and ServerList.recent().size() == 1
			and ServerList.recent()[0].title == ("Дача" if from_file else "Сад"), "the one picked goes on with the servers it was on: %s" % from_file)
		_check(PlayerCode.aside().size() == 1 and PlayerCode.aside()[0].name == ("Вова" if from_file else "Аня") and FileAccess.file_exists(map.call(pc, "of_phone")),
			"the other one waits aside, the maps are here")
		_check(PlayerCode.go_back(0, "") and PlayerCode.known() == (vova if from_file else newer) and pair.call() == (computer if from_file else phone)
			and PlayerCode.changed() == (not from_file) and not PlayerCode.entered(), "and comes back with its key pair")
		_check(PlayerCode.meets(PlayerCode.of_file("", FileAccess.get_file_as_string(top.path_join("phone/player.code")))) == (PlayerCode.OTHER if from_file else PlayerCode.SAME),
			"it is known again")
	# One who only played alone: no server knows them, so there is nothing to ask.
	on.call("alone")
	var alone := PlayerCode.mine()
	job = take.call(second, "alone")
	_check(not job.asks() and PlayerCode.known() == newer and pair.call() == phone and PlayerCode._all().aside[0].code == alone,
		"one who has been on no server goes on as the character of the file, unasked")
	# A file of a game before protocol 32 has the pair alone; one of a device that entered the code before it had a pair, the code alone.
	DirAccess.remove_absolute(top.path_join("phone/player.code"))
	job = take.call(pack.call("phone"), "old")
	_check(PlayerCode.known() == CharacterCode.of_device(PlayerKey.known()) and pair.call() == phone and not PlayerCode.entered(), "a file of before brings the first code")
	on.call("typed")
	PlayerCode.take(CODE, "")
	job = take.call(pack.call("typed"), "bare")
	_check(PlayerCode.known() == CODE and PlayerCode.entered() and PlayerKey.known() == null, "a code entered comes as one entered")
	# A stranger's file that says their code follows the one here: only the code of here could sign that.
	on.call("stranger")
	PlayerCode.mine()
	PlayerCode.change()
	var forged := PlayerCode._all().duplicate(true)
	on.call("pc_false")
	forged.moves[0][0] = Marshalls.raw_to_base64(CharacterCode.public_of(PlayerCode.key()))
	_check(PlayerCode.meets(PlayerCode.of_file("", JSON.stringify(forged))) == PlayerCode.OTHER, "a file cannot say that its code follows the one here")
	_check(PlayerCode.of_file("junk", "junk") == {} and PlayerCode.of_file("", "") == {} and PlayerCode.meets({}) == "", "junk brings nobody")
	OldSaves._remove(ProjectSettings.globalize_path(top))
	PlayerKey.path = was[0]
	ServerList.path = was[1]
	PlayerCode.forget()


## The journal goes into a player's reports: no code is in it, nor a key pair, whatever was done above.
func _test_unsaid(from: int) -> void:
	var lines := Journal.entries(true, from).map(Journal.line)
	var text := "\n".join(PackedStringArray(lines))
	var codes := []
	for line: String in lines:
		for word in line.split(" "):
			if CharacterCode.read(word) != "":
				codes.append(word)
	_check(lines.size() > 10 and codes.is_empty() and not text.contains(CODE) and not text.contains(CharacterCode.shown(CODE)) and not text.contains("PRIVATE KEY"),
		"the journal tells what was done with the code, never the code: %d lines, %s" % [lines.size(), codes])
