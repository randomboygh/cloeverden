extends RefCounted
## The cards lying on a table for them or on a common table with a pack (CardGames), from the party played there: before each
## player a few backs, in the middle the deck with the trump under it and the pairs thrown and beaten, face up. A
## card is two voxels by three with one of its suit's colour on it. `text` says in short what lies there, so that one
## model serves every party that looks alike; BoardModel puts it on the thing's model.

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


## What lies there for party `p` ({} for none): "k", then the backs before each, the deck's height with the trump's colour, the pairs.
static func text(p: Dictionary) -> String:
	if not Party.going(p):
		return "k"
	var held := ""
	for n: int in p.count:
		held += str(mini(n, HELD_MOST))
	var pairs := ""
	for pair: Array in p.table:
		pairs += _hue(pair[0]) + _hue(pair[1])
	return "k%s/%d%s/%s" % [held, ceili((p.deck - 1) / DECK_EACH) if p.deck > 1 else 0, _hue(p.trump) if p.deck > 0 else "-", pairs]


static func _hue(card: int) -> String:
	return "-" if card == Party.NONE else ("r" if Party.suit(card) >= 2 else "i")


## Lays what `said` (`text`) tells on model `m`: on the large table (`large`) or on a place of a common one, whose first voxel over the top is `at`.
static func lay(m, said: String, at: Vector3i, large: bool) -> void:
	var parts := said.substr(1).split("/")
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


## A card with its corner at `at`: its back for hue "", else its face; `across` lies on its side.
static func _card(m, at: Vector3i, hue: String, across := false) -> void:
	for a in 2:
		for b in 3:
			m.set_voxel(at + (Vector3i(b, 0, a) if across else Vector3i(a, 0, b)), BACK if hue == "" else PAPER)
	if hue != "":
		m.set_voxel(at + (Vector3i(2, 0, 1) if across else Vector3i(1, 0, 1)), RED if hue == "r" else INK)
