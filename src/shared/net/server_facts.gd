extends RefCounted
## What a server tells of itself to a game that has not joined it: its name, the players in it, whether it
## asks a password, where players may fight and how long a newcomer is safe there. The same dictionary goes
## two ways: as the server's card in the home network (Lan, JSON over UDP) and as the answer to
## Protocol.ABOUT over the WebSocket. Nothing of the world or of who plays is in it, nor the message of the
## day (that is for those let in). What comes in is from anyone, so `read` checks every value.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The mark of the dictionary, its key "g": another program's answer is not taken for a server.
const GAME := "cloeverden"
## Where players may fight players (Rules.pvp).
const MODES := ["off", "land", "all"]
## Letters of a server's name at most.
const TITLE_MOST := 32
## Players counted at most, and minutes of a newcomer's protection.
const PLAYERS_MOST := 999
const NEWCOMER_MOST := 100000


## The facts of a server named `title` with `online` players of `most`, that asks a `password` or not, runs
## the fighting mode `pvp` (Rules.pvp; one it does not know works as "land", Fights) and protects a newcomer for
## `newcomer` minutes of play. Short keys: a card has 512 bytes.
static func of(title: String, online: int, most: int, password: bool, pvp := "land", newcomer := 0) -> Dictionary:
	return {"g": GAME, "b": Protocol.build_version(), "c": Protocol.code_version(), "p": Protocol.VERSION,
		"name": Protocol.clean_text(title, TITLE_MOST), "n": online, "max": most, "pw": password,
		"pvp": pvp if pvp in MODES else "land", "nm": clampi(newcomer, 0, NEWCOMER_MOST)}


## The facts in `v` as the game shows them: {title, online, most, password, same (the same shared code and
## protocol as this game), pvp ("" from a server of before it was told), newcomer (minutes)}; {} for anything
## that is not a server of this game or has a value out of bounds.
static func read(v: Variant) -> Dictionary:
	if not v is Dictionary or not v.get("g") is String or v.g != GAME:
		return {}
	var n := _whole(v.get("n"), 0, PLAYERS_MOST)
	var most := _whole(v.get("max"), 1, PLAYERS_MOST)
	if n < 0 or most < 0:
		return {}
	var mode: Variant = v.get("pvp")
	return {"title": Protocol.clean_text(str(v.get("name", "")), TITLE_MOST), "online": n, "most": most,
		"password": v.get("pw") is bool and v.pw,
		"same": v.get("c") is String and v.c == Protocol.code_version()
			and _whole(v.get("p"), 0, 1 << 30) == Protocol.VERSION,
		"pvp": mode if mode is String and mode in MODES else "",
		"newcomer": maxi(0, _whole(v.get("nm"), 0, NEWCOMER_MOST))}


## The whole number in `v` (JSON gives a float, the socket an int), -1 when it is none or not between `low`
## and `high`.
static func _whole(v: Variant, low: int, high: int) -> int:
	if not (v is int or v is float and is_finite(v)):
		return -1
	return int(v) if v >= low and v <= high else -1
