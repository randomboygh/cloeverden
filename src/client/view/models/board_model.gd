extends RefCounted
## The pieces standing on the boards of a thing (BoardGames): the game table's and the boards laid on a common table, from
## the parties played there (`parties`). A piece is a column on its square, as high as it is strong, so that a board is read
## from the game's camera; a board nobody played on yet shows chess set up, one of a party over its last position.
## Where cards are played (CardGames) the cards lie so too (CardTableModel). Props keeps a model for each position (Props._keep_board).

const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")
const CardTableModel := preload("res://src/client/view/models/card_table_model.gd")

const LIGHT := Color8(250, 236, 204)
const DARK := Color8(92, 42, 36)
## The top of a king, light or dark.
const CROWN := Color8(226, 176, 60)
## How high a piece stands, by its number in the rules (ChessRules.PAWN…, DraughtsRules.MAN, DAME).
const CHESS := [0, 1, 2, 2, 2, 3, 3]
const DRAUGHTS := [0, 1, 2]
## The sides of a piece under its top are darker.
const UNDER := 0.74
const SIDE := 8


## What stands on each place of `e`: "" for one that is no board, else the letter of its game and the 64 squares, two
## letters each, or what cards lie there (CardTableModel.text). [] for a thing with no board.
static func places(e: Dictionary) -> Array:
	var out: Array = []
	for slot in Placed.party_room(e):
		out.append("")
		var parties: Array = e.get("parties", [])
		var p: Dictionary = parties[slot] if slot < parties.size() else {}
		if Placed.is_card_place(e, slot):
			out[slot] = CardTableModel.text(p)
		elif Placed.is_board(e, slot):
			var s := Party.first("chess") if p.is_empty() else Party.position(p)
			out[slot] = ("c" if p.is_empty() or p.game == "chess" else "d") + s.b.hex_encode()
	return out


## Model `m` of thing `item` with the pieces of `boards` (`places`) on it.
static func with_pieces(m, item: String, boards: Array):
	var set = m.get_script().new()
	var rec := Items.get_item(item)
	var levels := Placed.top_levels(item)
	var n: int = Placed.sizes.get(rec.get("prop", ""), 1)
	var own: bool = rec.get("board_game", false) or rec.get("card_game", false)
	for p: Vector3i in m.voxels:
		# The pack that lies on a table is dealt out while a party goes on.
		if own or not _dealt(boards, p, levels, n):
			set.set_voxel(p, m.voxels[p], m.foliage.has(p))
	if own:
		var top := 0
		for p: Vector3i in m.voxels:
			top = maxi(top, p.y + 1)
		if CardTableModel.tells(boards[0]):
			CardTableModel.lay(set, boards[0], Vector3i(0, top, 0), true)
		else:
			_stand(set, boards[0], Vector3i(0, top, 0), 2)
		return set
	for slot in mini(boards.size(), n * n * levels.size()):
		if boards[slot] != "":
			var s := slot % (n * n)
			var at := Vector3i((s % n) * 8, levels[slot / (n * n)] + 1, (s / n) * 8)
			if CardTableModel.tells(boards[slot]):
				CardTableModel.lay(set, boards[slot], at, false)
			else:
				_stand(set, boards[slot], at, 1)
	return set


## Whether voxel `p` is of a pack whose cards are on the table now.
static func _dealt(boards: Array, p: Vector3i, levels: Array, n: int) -> bool:
	for i in levels.size():
		var slot := i * n * n + p.z / 8 * n + p.x / 8
		if p.y > levels[i] and p.y <= levels[i] + 2 and p.x < n * 8 and p.z < n * 8 and slot < boards.size() and boards[slot].length() > 1 and CardTableModel.tells(boards[slot]):
			return true
	return false


## The pieces of `board` on squares `step` voxels wide, the first of them at `at`.
static func _stand(m, board: String, at: Vector3i, step: int) -> void:
	var chess := board[0] == "c"
	var squares := board.substr(1).hex_decode()
	for s in squares.size():
		var kind := squares[s] & 7
		if kind == 0:
			continue
		var high: int = CHESS[kind] if chess else DRAUGHTS[kind]
		var colour := DARK if squares[s] & 8 else LIGHT
		for y in high:
			var c := colour if y == high - 1 else colour * Color(UNDER, UNDER, UNDER)
			if y == high - 1 and chess and kind == 6:
				c = CROWN
			for a in step * step:
				# A bishop and a knight on wide squares have a narrow top.
				if step > 1 and y > 0 and y == high - 1 and kind in [2, 3] and chess and a % step == 1:
					continue
				m.set_voxel(at + Vector3i(s % SIDE * step + a % step, y, s / SIDE * step + a / step), c * Color(0.9, 0.9, 0.9) if a % step else c)
