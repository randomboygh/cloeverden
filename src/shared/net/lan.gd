extends RefCounted
## Servers found by themselves in the home network (queue 2ж item 6; docs/systems/network/
## lan.md): what the server (src/server/lan_beacon.gd) and the game's «Присоединиться»
## (src/client/net/lan_finder.gd) say to each other over UDP, beside the WebSocket the game
## is played over. A game asks every machine of its networks by a broadcast to ASK_PORT
## (ASK, a few bytes); a server there answers the one who asked with its card (a JSON
## dictionary: the game, the build, the protocol, the WebSocket's port, the name, the
## players and whether a password is asked), and every ANNOUNCE seconds also broadcasts
## the card to HEAR_PORT, so it is found when one side's Wi-Fi drops broadcasts. Two
## ports, so a server and a game on one computer can each bind theirs. Nothing of it runs
## in the browser (no UDP there). Everything that comes in is checked here (`card_of`):
## a packet from anyone in the network is not trusted.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The port servers hear the games' questions on, and the port games hear the servers' cards on.
const ASK_PORT := 7778
const HEAR_PORT := 7779
## The question: the game's name in bytes, so another program's broadcast is not answered.
const ASK := "CLOEVERDEN?"
## The mark of a card, its key "g".
const GAME := "cloeverden"
## Seconds between a server's broadcasts of its card, and between a game's questions.
const ANNOUNCE := 3.0
const ASK_EVERY := 2.0
## Seconds a server stays listed after its last card.
const FORGET_AFTER := 8.0
## Bytes of a packet at most: a bigger one is not read.
const PACKET_MOST := 512
## Letters of a server's name shown at most.
const TITLE_MOST := 32


## The card a server sends: its WebSocket's `port`, `title`, players `online` of `most`,
## whether it asks a `password`.
static func card(port: int, title: String, online: int, most: int, password: bool) -> PackedByteArray:
	return JSON.stringify({"g": GAME, "b": Protocol.build_version(), "c": Protocol.code_version(), "p": Protocol.VERSION, "port": port,
		"name": Protocol.clean_text(title, TITLE_MOST), "n": online, "max": most, "pw": password}).to_utf8_buffer()


## The question's bytes.
static func ask() -> PackedByteArray:
	return ASK.to_ascii_buffer()


## Whether `bytes` are a game's question.
static func is_ask(bytes: PackedByteArray) -> bool:
	return bytes.size() == ASK.length() and bytes.get_string_from_ascii() == ASK


## The server a card from `ip` names: {url, title, online, most, password, same (the same
## build and protocol as this game)}; {} for anything that is not a card of this game or
## has a value out of bounds.
static func card_of(bytes: PackedByteArray, ip: String) -> Dictionary:
	if bytes.is_empty() or bytes.size() > PACKET_MOST or not is_private(ip) or ip.count(".") != 3:
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not d.get("g") is String or d.g != GAME:
		return {}
	var port: Variant = d.get("port")
	var n: Variant = d.get("n")
	var most: Variant = d.get("max")
	if not (port is float or port is int) or not (n is float or n is int) or not (most is float or most is int):
		return {}
	if int(port) < 1 or int(port) > 65535 or int(n) < 0 or int(most) < 1 or int(n) > 999 or int(most) > 999:
		return {}
	var title: String = Protocol.clean_text(str(d.get("name", "")), TITLE_MOST)
	return {"url": "ws://%s:%d" % [ip, int(port)], "title": title, "online": int(n), "most": int(most),
		"password": d.get("pw") is bool and d.pw,
		"same": d.get("c") is String and d.c == Protocol.code_version() and d.get("p") is float and int(d.p) == Protocol.VERSION}


## Whether `ip` is an address of a home network (or this machine): only those are
## answered and listed, so a server open to the internet answers no stranger's question.
static func is_private(ip: String) -> bool:
	if ip.count(".") == 3:
		var p := ip.split(".")
		var a := int(p[0])
		var b := int(p[1])
		return a == 10 or a == 127 or (a == 172 and b >= 16 and b <= 31) or (a == 192 and b == 168) \
			or (a == 169 and b == 254)
	var low := ip.to_lower()
	return low == "::1" or low.begins_with("fe80:") or low.begins_with("fc") or low.begins_with("fd")


## Where a broadcast goes: every network at once, and each home network of this machine
## by its own broadcast address (as a /24, the home routers' usual): on a computer of
## several networks the first reaches only one of them.
static func broadcasts() -> PackedStringArray:
	var out := PackedStringArray(["255.255.255.255"])
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and is_private(ip) and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			var b := ip.substr(0, ip.rfind(".")) + ".255"
			if not b in out:
				out.append(b)
	return out
