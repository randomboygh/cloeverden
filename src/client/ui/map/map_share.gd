extends Node
## The explored map shared with a teammate standing near (backlog 2к item 7): while a teammate is
## within Teams.MAP_REACH, the game passes them its map a piece at a time (Minimap.PIECE by PIECE
## chunks, its pixels packed with zstd, Protocol.MAP_PIECE through the server), the pieces nearest
## to the player first, at most SEND_BYTES a step; a piece goes again to the same teammate only
## once it was painted since (Minimap.stamps). A piece that comes is laid under the player's own map
## (take): only where the player has seen nothing yet does the teammate's land show, paler than their
## own until they see it themselves (Minimap.PALE; user's pick 2026-12-21), kept in the save with it; once a teammate's pieces stop coming for QUIET seconds
## the player is told «Карта дополнена: …» when anything was added. Every player's game keeps its map (MapKeeper), so
## what a teammate was passed is remembered with the player's own (to_dict) and not passed again at every visit; all of it goes
## to them once more after REMEMBER, in case their game lost it. `minimap` and `game` are set
## by Hud. The map of the caves (CaveMap) goes the same way, its pieces (Vector3i) among the land's by where they lie,
## laid only where the player saw nothing of that band (CaveMap.take). So do the deposits seen (Deposits.piece, whose keys
## have the band Deposits.PIECE_BAND).

const Teams := preload("res://src/shared/game/people/teams.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const Deposits := preload("res://src/client/game/deposits.gd")

## Seconds between steps (what is passed, who is near).
const STEP_TIME := 0.25
## The most bytes passed a step: under the server's budget (Teams.MAP_RATE).
const SEND_BYTES := int(Teams.MAP_RATE * STEP_TIME * 0.8)
## The most pieces looked at a step (empty ones are counted, those passed already only skipped, at
## most SCAN of them): the walk goes round the order again from the nearest once at its end.
const LOOKS := 48
const SCAN := 512
## How near a teammate must stand, in cells: a little within the server's reach, so a piece is
## not refused for a step's walk.
const REACH_CELLS := Teams.MAP_REACH / WorldData.CELL - 1.0
## Seconds the order of the pieces is kept before it is made again from where the player is.
const ORDER_TIME := 5.0
## Seconds with no piece from a teammate before the player is told what came.
const QUIET := 4.0
## Seconds what a teammate was passed is remembered, and of how many teammates at most.
const REMEMBER := 7 * 86400
const MATES_MOST := 32
## A teammate's piece opens no new region of the land's map (Minimap.REGION chunks a side, 256 KB in the memory and as much
## on the card) once the map holds this many: another's game sends what it likes, and the map kept with it opens at every
## start. The nearest pieces come first, and those of the regions there are still laid (the caves': CaveMap.TAKEN_MOST).
const REGIONS_MOST := 512

## The pieces that came from a teammate added something to the map, and no more come.
signal added

var minimap
var game
## What each teammate was passed: {id: {piece: stamp}}, and when the first of it was (Unix time).
var sent := {}
var since := {}
## The pieces of the map nearest to the player first (made again every ORDER_TIME), and how far each
## teammate's walk along it got: {id: index}.
var order: Array = []
var _cursor := {}
var _order_at := -1000.0
## What `order` was made of: the player's piece and how many regions there were (_make_order).
var _order_of: Array = []
## The teammates a piece came from with something new: {id: [pieces added, when the last came
## (Time seconds)]}.
var got := {}
var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = STEP_TIME
	step(Time.get_ticks_msec() / 1000.0)


## Passes the teammates near what they lack, as much as a step may; tells what came from those quiet now.
func step(now: float) -> void:
	if minimap == null or game == null or game.get("team") == null:
		return
	_tell_quiet(now)
	var near: Array = []
	for m: Array in game.team.mates:
		if Vector2(m[2] - minimap.player_cell).length() <= REACH_CELLS:
			near.append(m[0])
	if near.is_empty() or game.get("net") == null:
		return
	if now - _order_at >= ORDER_TIME:
		_make_order()
		_order_at = now
	var budget := SEND_BYTES
	for id: int in near:
		budget -= _send_to(id, budget)
		if budget <= 0:
			break


## Every piece of the regions explored, nearest to the player first; each teammate's walk starts again. The order is
## made anew only when the player stands in another piece or a region was added: a map kept from visit to visit has
## thousands of pieces.
func _make_order() -> void:
	var side: float = WorldData.CHUNK * minimap.PIECE
	var here := Vector2(floorf(minimap.player_cell.x / side), floorf(minimap.player_cell.y / side))
	var per: int = minimap.REGION / minimap.PIECE
	_cursor.clear()
	var ores: Array = minimap.deposits.pieces() if minimap.deposits != null else []
	var now := [here, minimap.regions.size(), minimap.caves.regions.size(), ores.size()]
	if now == _order_of:
		return
	_order_of = now
	order.clear()
	var far := {}
	for rk: Vector2i in minimap.regions:
		for z in per:
			for x in per:
				var p := rk * per + Vector2i(x, z)
				order.append(p)
				far[p] = here.distance_squared_to(Vector2(p))
	# The caves' pieces (CaveMap, Vector3i: x, band, z) among them by where they lie.
	var cave_side: float = minimap.caves.PIECE_PX
	var cave_here := Vector2(minimap.player_cell) / cave_side
	var scale := side / cave_side
	# and the deposits' (squares as large).
	for p: Vector3i in minimap.caves.pieces() + ores:
		order.append(p)
		far[p] = cave_here.distance_squared_to(Vector2(p.x, p.z)) / (scale * scale)
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return far[a] < far[b])


## Passes teammate `id` the next pieces they lack, at most `budget` bytes; the bytes passed.
func _send_to(id: int, budget: int) -> int:
	if not sent.has(id):
		_make_room()
		sent[id] = {}
		since[id] = int(Time.get_unix_time_from_system())
	var had: Dictionary = sent[id]
	var i: int = _cursor.get(id, 0)
	if i >= order.size():
		i = 0
	var spent := 0
	var looks := 0
	var scanned := 0
	while i < order.size() and looks < LOOKS and scanned < SCAN and spent < budget:
		var p: Variant = order[i]
		i += 1
		scanned += 1
		var stamp: int = _stamps_of(p).get(p, 0)
		if int(had.get(p, -1)) == stamp:
			continue
		looks += 1
		had[p] = stamp
		var data := _bytes_of(p)
		if data.is_empty() or data.size() > Teams.MAP_PIECE_MOST:
			continue
		spent += data.size()
		game.net.request(Protocol.MAP_PIECE, [id, p, data]).then(_refused.bind(id, p, stamp))
	_cursor[id] = i
	return spent


## How often the pieces of the kind of `p` were painted: of the land, of the caves or of the deposits.
func _stamps_of(p: Variant) -> Dictionary:
	if not p is Vector3i:
		return minimap.stamps
	return minimap.deposits.stamps if p.y == Deposits.PIECE_BAND else minimap.caves.stamps


## Piece `p` as it goes to a teammate, empty where there is nothing to show.
func _bytes_of(p: Variant) -> PackedByteArray:
	if p is Vector3i and p.y == Deposits.PIECE_BAND:
		return minimap.deposits.piece(p)
	var img: Image = minimap.caves.piece_image(p) if p is Vector3i else piece_image(p)
	if img == null or img.is_invisible():
		return PackedByteArray()
	return img.get_data().compress(FileAccess.COMPRESSION_ZSTD)


## What the teammate met longest ago was passed is forgotten when MATES_MOST are remembered.
func _make_room() -> void:
	if sent.size() < MATES_MOST:
		return
	var oldest: int = sent.keys()[0]
	for id: int in since:
		if since[id] < since[oldest]:
			oldest = id
	sent.erase(oldest)
	since.erase(oldest)


## What each teammate was passed, for the next visits (MapKeeper), with how often each piece was painted by now; {}
## while nobody was passed anything.
func to_dict() -> Dictionary:
	if sent.is_empty():
		return {}
	var deep: Dictionary = minimap.caves.stamps
	if minimap.deposits != null and not minimap.deposits.stamps.is_empty():
		deep = deep.merged(minimap.deposits.stamps)
	return {"sent": sent, "since": since, "land": minimap.stamps, "caves": deep}


## Takes what the visits before passed (to_dict, read from a file) but what is older than REMEMBER; before anything of
## the map is painted.
func from_dict(d: Dictionary) -> void:
	for key: String in ["sent", "since", "land", "caves"]:
		if not d.get(key) is Dictionary:
			return
	var now := int(Time.get_unix_time_from_system())
	for id: Variant in d.sent:
		var at: Variant = d.since.get(id)
		if id is int and at is int and now - at < REMEMBER and d.sent[id] is Dictionary:
			sent[id] = d.sent[id]
			since[id] = at
	for p: Variant in d.land:
		if p is Vector2i and d.land[p] is int:
			minimap.stamps[p] = d.land[p]
	for p: Variant in d.caves:
		if p is Vector3i and d.caves[p] is int:
			if p.y != Deposits.PIECE_BAND or minimap.deposits != null:
				_stamps_of(p)[p] = d.caves[p]


## A piece the server did not pass (too far, the budget) is passed again once the teammate is near.
func _refused(passed: Variant, id: int, p: Variant, stamp: int) -> void:
	if passed != true and sent.has(id) and int(sent[id].get(p, -1)) == stamp:
		sent[id].erase(p)
		_cursor[id] = 0


## The pixels of piece `p` of the player's map, null where nothing of its region was seen.
func piece_image(p: Vector2i) -> Image:
	var per: int = minimap.REGION / minimap.PIECE
	var rk := Vector2i(floori(p.x / float(per)), floori(p.y / float(per)))
	if not minimap.regions.has(rk):
		return null
	var px: int = minimap.PIECE_PX
	var img: Image = minimap.regions[rk].image
	return img.get_region(Rect2i((p.x - rk.x * per) * px, (p.y - rk.y * per) * px, px, px))


## Piece `p` of teammate `from`'s map came (`data`, its pixels packed): laid under the player's own
## map (a Vector3i: of the caves, CaveMap.take); true when it showed anything new.
func take(from: int, p: Variant, data: PackedByteArray) -> bool:
	if minimap == null or data.is_empty() or data.size() > Teams.MAP_PIECE_MOST:
		return false
	if p is Vector3i and p.y == Deposits.PIECE_BAND:
		var day: int = game.clock.day if game != null and game.get("clock") != null else 0
		if minimap.deposits == null or not minimap.deposits.take_piece(p, data, day):
			return false
		_got(from, p, minimap.deposits.stamps[p] - 1)
		return true
	if p is Vector3i:
		var side: int = minimap.caves.PIECE_PX
		if not minimap.caves.take(p, data.decompress(side * side * 4, FileAccess.COMPRESSION_ZSTD)):
			return false
		_got(from, p, minimap.caves.stamps.get(p, 1) - 1)
		return true
	if not p is Vector2i:
		return false
	var px: int = minimap.PIECE_PX
	var raw := data.decompress(px * px * 4, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != px * px * 4:
		return false
	var theirs := Image.create_from_data(px, px, false, Image.FORMAT_RGBA8, raw)
	var per: int = minimap.REGION / minimap.PIECE
	var rk := Vector2i(floori(p.x / float(per)), floori(p.y / float(per)))
	if not minimap.regions.has(rk) and (minimap.regions.size() >= REGIONS_MOST or theirs.is_invisible()):
		return false
	var r: Dictionary = minimap.region(rk)
	var img: Image = r.image
	var at := Vector2i((p.x - rk.x * per) * px, (p.y - rk.y * per) * px)
	var own := img.get_region(Rect2i(at, Vector2i(px, px))).get_data()
	# Only where the player has seen nothing, the teammate's land in their colours, marked as not seen by the player
	# (alpha Minimap.PALE, drawn paler until the player paints it themselves): one piece's pixels, a few thousand.
	var changed := false
	for i in range(3, raw.size(), 4):
		if own[i] == 0 and raw[i] != 0:
			own[i - 3] = raw[i - 3]
			own[i - 2] = raw[i - 2]
			own[i - 1] = raw[i - 1]
			own[i] = Minimap.PALE
			changed = true
	if not changed:
		return false
	theirs = Image.create_from_data(px, px, false, Image.FORMAT_RGBA8, own)
	minimap.lay_piece(p, theirs)
	var stamp: int = minimap.stamps.get(p, 0)
	minimap.bump(p)
	_got(from, p, stamp)
	return true


## A piece `p` (stamped `stamp` before) came from `from` with something new: the teammate was passed it as it was,
## so they have what it holds now too; told once they are quiet.
func _got(from: int, p: Variant, stamp: int) -> void:
	if sent.has(from) and int(sent[from].get(p, -1)) == stamp:
		sent[from][p] = stamp + 1
	var g: Array = got.get(from, [0, 0.0])
	got[from] = [int(g[0]) + 1, Time.get_ticks_msec() / 1000.0]


## Tells the player of each teammate whose pieces stopped coming QUIET seconds ago.
func _tell_quiet(now: float) -> void:
	for id: int in got.keys():
		if now - float(got[id][1]) < QUIET:
			continue
		got.erase(id)
		added.emit()
		var name := ""
		for m: Array in game.team.mates:
			if m[0] == id:
				name = str(m[1])
		if game.get("hud") != null:
			game.hud.toast(Lang.line("[map_added_by]", [name]))
