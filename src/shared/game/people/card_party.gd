extends RefCounted
## A party of a card game (backlog 2аг item 12а) as plain data, kept in the record of the thing it is played on beside the
## board games' (Placed, `parties`; BoardParty): {} for none, else:
## "game" one of GAMES; "rule" one of its rules (RULES); "secs" the seconds a player has for a move (0 no clock); "stage" one
## of STAGES; "who" the players' numbers by seat, clockwise, and "names" theirs; "n" grows with each change; "at" when the
## ones to move began to think, by the server's clock of run "run"; "day" the game day of the last act; "end" why it is over
## (one of ENDS) and "fool" who lost (0 nobody), kept into the next party at the same table.
## Durak's own (DurakRules): "count" the cards each holds, "drawn" a number for each that grows as their cards change, "gone" who
## left, "idle" whose time ran out last, "said" who throws no more, "deck" the cards left in it, "trump" the card that
## lies open under it, "table" the pairs [the card thrown, the one it is beaten with or -1], "att" and "def" the seats of who
## leads and who beats, "most" the cards that may be thrown now, "taking" whether the one beating takes, "first" whether
## nothing was beaten off yet.
## "hidden" is the server's alone: {"deck": the cards in it, the last on top, "hands": each one's}. The save has it, no player
## is ever told of it (`open`, Placed.told): each asks for their own cards (CARD_HAND).
## A card is a number: its suit times 13 and its rank from the two (0) to the ace (12). No node, no world.

const BoardParty := preload("res://src/shared/game/people/board_party.gd")

const GAMES := ["durak"]
const RULES := {"durak": ["throw", "pass"]}
const SECS := [30, 60, 0]
const STAGES := ["seats", "play", "over"]
const ENDS := ["", "fool", "draw", "left", "closed"]
const SEATS := 6
const LEAST := 2
const RANKS := 13
const CARDS := 52
## No card.
const NONE := -1
const NAME_LONG := BoardParty.NAME_LONG


static func suit(card: int) -> int:
	return card / RANKS


static func rank(card: int) -> int:
	return card % RANKS


static func begin(game: String, rule: String, secs: int, id: int, name: String, now: float, day: float) -> Dictionary:
	return {"game": game, "rule": rule, "secs": secs, "stage": "seats", "who": [id], "names": [name.left(NAME_LONG)], "n": 1,
		"at": now, "run": BoardParty.RUN, "day": day, "end": "", "fool": 0}


## Whether `p` is a party of cards, one of a board has other fields.
static func is_cards(p: Dictionary) -> bool:
	return p.get("game", "") in GAMES


static func waiting(p: Dictionary) -> bool:
	return not p.is_empty() and p.stage == "seats"


static func going(p: Dictionary) -> bool:
	return not p.is_empty() and p.stage == "play"


## The seat of player `id`, -1 for one who only looks on.
static func seat_of(p: Dictionary, id: int) -> int:
	return p.who.find(id) if not p.is_empty() and id > 0 else -1


## Party `p` as the players are told of it: without what lies hidden.
static func open(p: Dictionary) -> Dictionary:
	if not p.has("hidden"):
		return p
	var out := p.duplicate()
	out.erase("hidden")
	return out


## Party `d` of a save or another's record, every field of its type and within its bounds; {} for what is none.
static func clean(d: Variant) -> Dictionary:
	if not d is Dictionary or not d.get("game") in GAMES or not d.get("stage") in STAGES:
		return {}
	var who := _numbers(d.get("who"), 0, 1 << 53)
	var seats := who.size()
	if seats < 1 or seats > SEATS or not d.get("names") is Array or d.names.size() != seats:
		return {}
	var secs := _number(d.get("secs"), 0)
	var p := {"game": d.game, "rule": d.rule if d.get("rule") in RULES[d.game] else RULES[d.game][0], "secs": secs if secs in SECS else 0,
		"stage": d.stage, "who": who, "names": d.names.map(func(n: Variant) -> String: return str(n).left(NAME_LONG)), "n": _number(d.get("n"), 1),
		"at": _real(d.get("at")), "run": _number(d.get("run"), 0), "day": _real(d.get("day")),
		"end": d.end if d.get("end") in ENDS else "", "fool": _number(d.get("fool"), 0)}
	if p.stage == "seats":
		return p
	for k: String in ["count", "drawn"]:
		p[k] = _numbers(d.get(k), 0, 1 << 30)
	for k: String in ["gone", "idle", "said"]:
		p[k] = _flags(d.get(k))
	for k: String in ["count", "drawn", "gone", "idle", "said"]:
		if p[k].size() != seats:
			return {}
	for k: String in ["att", "def"]:
		p[k] = clampi(_number(d.get(k), 0), 0, seats - 1)
	p.deck = clampi(_number(d.get("deck"), 0), 0, CARDS)
	p.trump = clampi(_number(d.get("trump"), 0), 0, CARDS - 1)
	p.most = clampi(_number(d.get("most"), 0), 0, SEATS)
	p.taking = d.get("taking") is bool and d.taking
	p.first = d.get("first") is bool and d.first
	p.table = []
	for pair: Variant in d.table if d.get("table") is Array else []:
		var two := _numbers(pair, NONE, CARDS - 1)
		if two.size() == 2 and two[0] != NONE and p.table.size() < SEATS:
			p.table.append(two)
	var hidden: Variant = d.get("hidden")
	if hidden is Dictionary and hidden.get("hands") is Array and hidden.hands.size() == seats:
		p.hidden = {"deck": _numbers(hidden.get("deck"), 0, CARDS - 1), "hands": hidden.hands.map(func(h: Variant) -> Array: return _numbers(h, 0, CARDS - 1))}
		if not _whole(p):
			p.erase("hidden")
	return p


## Whether what is hidden agrees with what is told, and no card is there twice.
static func _whole(p: Dictionary) -> bool:
	var all: Array = p.hidden.deck.duplicate()
	for i in p.who.size():
		if p.hidden.hands[i].size() != p.count[i]:
			return false
		all.append_array(p.hidden.hands[i])
	for pair: Array in p.table:
		all.append_array(pair.filter(func(c: int) -> bool: return c != NONE))
	var seen := {}
	for c: int in all:
		seen[c] = true
	return seen.size() == all.size() and p.hidden.deck.size() == p.deck


static func _numbers(list: Variant, least: int, most: int) -> Array:
	if not list is Array or list.size() > CARDS or not list.all(func(x: Variant) -> bool: return (x is int or x is float) and is_finite(x)):
		return []
	return list.map(func(x: Variant) -> int: return clampi(int(x), least, most))


static func _flags(list: Variant) -> Array:
	return list.map(func(x: Variant) -> bool: return x is bool and x) if list is Array and list.size() <= SEATS else []


static func _number(x: Variant, other: int) -> int:
	return int(x) if (x is int or x is float) and is_finite(x) else other


static func _real(x: Variant) -> float:
	return float(x) if (x is int or x is float) and is_finite(x) else 0.0
