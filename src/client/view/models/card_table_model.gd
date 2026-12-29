extends RefCounted
## The cards lying on a table for them or on a common table with a pack (CardGames), from the party played there: before each
## player a few backs, in the middle the deck with the trump under it and the pairs thrown and beaten, face up. A
## card is two voxels by three with one of its suit's colour on it. `text` says in short what lies there, so that one
## model serves every party that looks alike. At poker the cards of the middle, the bank and each one's chips. BoardModel puts it on the thing's model.

const Party := preload("res://src/shared/game/people/card_party.gd")

const PAPER := Color8(250, 240, 214)
const BACK := Color8(40, 84, 120)
const RED := Color8(196, 48, 50)
const INK := Color8(44, 42, 60)
## The backs before each seat of the large table, clockwise from the north-west: [x, z, laid across].
const SEATS := [[8, 4, false], [18, 4, false], [25, 12, true], [18, 25, false], [8, 25, false], [4, 12, true]]
## The seats taken by a party of so many.
const TAKEN := {1: [0], 2: [0, 3], 3: [0, 2, 4], 4: [0, 1, 3, 4], 5: [0, 1, 2, 3, 4], 6: [0, 1, 2, 3, 4, 5]}
const HELD_MOST := 3
## How many cards one voxel of the deck's height is.
const DECK_EACH := 9.0
## The colours of the chips of a pile from its foot up, and what chips make it one higher.
const CHIPS := [Color8(222, 200, 160), Color8(196, 58, 60), Color8(70, 140, 84), Color8(56, 70, 120)]
const CHIPS_EACH := [1, 15, 50, 150]
## Where each seat's chips lie on the large table, as SEATS.
const PILES := [[15, 5], [25, 6], [26, 20], [25, 25], [15, 27], [5, 20]]


## Whether `said` tells of cards.
static func tells(said: String) -> bool:
	return said.begins_with("k") or said.begins_with("p")


## What lies there for party `p` ({} for none): at poker "p", the backs before each, the cards of the middle, how high the bank is and each one's
## chips; else "k", then the backs before each, the deck's height with the trump's colour, the pairs.
static func text(p: Dictionary) -> String:
	if not Party.going(p):
		return "k"
	if p.game == "poker":
		var piles := ""
		var backs := ""
		for s in p.who.size():
			backs += "2" if p.count[s] == 2 and p.shown[s].is_empty() else "0"
			piles += str(_high(p.chips[s]))
		return "p%s/%s/%d/%s" % [backs, "".join(p.board.map(_hue)), _high(p.put.reduce(func(a: int, b: int) -> int: return a + b, 0)), piles]
	var held := ""
	for n: int in p.count:
		held += str(mini(n, HELD_MOST))
	var pairs := ""
	for pair: Array in p.table:
		pairs += _hue(pair[0]) + _hue(pair[1])
	return "k%s/%d%s/%s" % [held, ceili((p.deck - 1) / DECK_EACH) if p.deck > 1 else 0, _hue(p.trump) if p.deck > 0 else "-", pairs]


static func _high(chips: int) -> int:
	return CHIPS_EACH.filter(func(n: int) -> bool: return chips >= n).size()


static func _hue(card: int) -> String:
	return "-" if card == Party.NONE else ("r" if Party.suit(card) >= 2 else "i")


## Lays what `said` (`text`) tells on model `m`: on the large table (`large`) or on a place of a common one, whose first voxel over the top is `at`.
static func lay(m, said: String, at: Vector3i, large: bool) -> void:
	var parts := said.substr(1).split("/")
	if said[0] == "p":
		_lay_poker(m, parts, at, large)
		return
	if parts.size() < 3:
		if large:
			for y in 2:
				_card(m, at + Vector3i(12, y, 14), "")
			for i in 3:
				_card(m, at + Vector3i(15 + i * 2, i, 14 + i % 2), "r" if i % 2 == 0 else "i")
		return
	if large:
		var seats: Array = TAKEN[clampi(parts[0].length(), 1, SEATS.size())]
		for s in seats.size():
			var seat: Array = SEATS[seats[s]]
			for i in parts[0][s].to_int():
				_card(m, at + Vector3i(seat[0] + (0 if seat[2] else i * 3), 0, seat[1] + (i * 3 if seat[2] else 0)), "", seat[2])
	var deck := at + (Vector3i(9, 0, 14) if large else Vector3i(0, 0, 1))
	if parts[1][1] != "-":
		_card(m, deck + Vector3i(1, 0, 0), parts[1][1], true)
	for y in parts[1][0].to_int():
		_card(m, deck + Vector3i(0, y, 0), "")
	for i in parts[2].length() / 2:
		# The place of a pack has room for four.
		if not large and i > 3:
			break
		var to := at + (Vector3i(14 + i % 3 * 4, 0, 11 + i / 3 * 6) if large else Vector3i(4 if i % 2 == 0 else 6, 0, i / 2 * 4))
		_card(m, to, parts[2][i * 2])
		if parts[2][i * 2 + 1] != "-":
			_card(m, to + Vector3i(1 if large else 0, 1, 1), parts[2][i * 2 + 1])


static func _lay_poker(m, parts: PackedStringArray, at: Vector3i, large: bool) -> void:
	var seats: Array = TAKEN[clampi(parts[0].length(), 1, SEATS.size())]
	if large:
		for s in seats.size():
			var seat: Array = SEATS[seats[s]]
			for i in parts[0][s].to_int():
				_card(m, at + Vector3i(seat[0] + (0 if seat[2] else i * 3), 0, seat[1] + (i * 3 if seat[2] else 0)), "", seat[2])
			_pile(m, at + Vector3i(PILES[seats[s]][0], 0, PILES[seats[s]][1]), parts[3][s].to_int())
	for i in parts[1].length():
		# A place of a common table: three in a row and two under them.
		_card(m, at + (Vector3i(9 + i * 3, 0, 13) if large else Vector3i(i % 3 * 3, 0, i / 3 * 4)), parts[1][i])
	_pile(m, at + (Vector3i(15, 0, 19) if large else Vector3i(7, 0, 5)), parts[2].to_int())


static func _pile(m, at: Vector3i, high: int) -> void:
	for y in high:
		m.set_voxel(at + Vector3i(0, y, 0), CHIPS[y])


## A card with its corner at `at`: its back for hue "", else its face; `across` lies on its side.
static func _card(m, at: Vector3i, hue: String, across := false) -> void:
	for a in 2:
		for b in 3:
			m.set_voxel(at + (Vector3i(b, 0, a) if across else Vector3i(a, 0, b)), BACK if hue == "" else PAPER)
	if hue != "":
		m.set_voxel(at + (Vector3i(2, 0, 1) if across else Vector3i(1, 0, 1)), RED if hue == "r" else INK)
