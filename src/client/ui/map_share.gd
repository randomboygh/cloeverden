extends Node
## The explored map shared with a teammate standing near (backlog 2к item 7): while a teammate is
## within Teams.MAP_REACH, the game passes them its map a piece at a time (Minimap.PIECE by PIECE
## chunks, its pixels packed with zstd, Protocol.MAP_PIECE through the server), the pieces nearest
## to the player first, at most SEND_BYTES a step; a piece goes again to the same teammate only
## once it was painted since (Minimap.stamps). A piece that comes is laid under the player's own map
## (take): only where the player has seen nothing yet does the teammate's land show, paler than their
## own until they see it themselves (Minimap.PALE; user's pick 2026-12-21), kept in the save with it; once a teammate's pieces stop coming for QUIET seconds
## the player is told «Карта дополнена: …» when anything was added. What passed is not kept: a
## teammate who left the world and came back is passed the map again. `minimap` and `game` are set
## by Hud.

const Teams := preload("res://src/shared/game/teams.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Minimap := preload("res://src/client/ui/minimap.gd")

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

var minimap
var game
## What each teammate was passed: {id: {piece: stamp}}.
var sent := {}
## The pieces of the map nearest to the player first (made again every ORDER_TIME), and how far each
## teammate's walk along it got: {id: index}.
var order: Array[Vector2i] = []
var _cursor := {}
var _order_at := -1000.0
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
	var present := {}
	for m: Array in game.team.mates:
		present[m[0]] = true
		if Vector2(m[2] - minimap.player_cell).length() <= REACH_CELLS:
			near.append(m[0])
	for id: int in sent.keys():
		if not present.has(id):
			sent.erase(id)
			_cursor.erase(id)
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


## Every piece of the regions explored, nearest to the player first; each teammate's walk starts again.
func _make_order() -> void:
	var side: float = WorldData.CHUNK * minimap.PIECE
	var here := Vector2(floorf(minimap.player_cell.x / side), floorf(minimap.player_cell.y / side))
	var per: int = minimap.REGION / minimap.PIECE
	order.clear()
	for rk: Vector2i in minimap.regions:
		for z in per:
			for x in per:
				order.append(rk * per + Vector2i(x, z))
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return here.distance_squared_to(Vector2(a)) < here.distance_squared_to(Vector2(b)))
	_cursor.clear()


## Passes teammate `id` the next pieces they lack, at most `budget` bytes; the bytes passed.
func _send_to(id: int, budget: int) -> int:
	var had: Dictionary = sent.get(id, {})
	sent[id] = had
	var i: int = _cursor.get(id, 0)
	if i >= order.size():
		i = 0
	var spent := 0
	var looks := 0
	var scanned := 0
	while i < order.size() and looks < LOOKS and scanned < SCAN and spent < budget:
		var p: Vector2i = order[i]
		i += 1
		scanned += 1
		var stamp: int = minimap.stamps.get(p, 0)
		if int(had.get(p, -1)) == stamp:
			continue
		looks += 1
		had[p] = stamp
		var img: Image = piece_image(p)
		if img == null or img.is_invisible():
			continue
		var data := img.get_data().compress(FileAccess.COMPRESSION_ZSTD)
		if data.size() > Teams.MAP_PIECE_MOST:
			continue
		spent += data.size()
		game.net.request(Protocol.MAP_PIECE, [id, p, data]).then(_refused.bind(id, p, stamp))
	_cursor[id] = i
	return spent


## A piece the server did not pass (too far, the budget) is passed again once the teammate is near.
func _refused(passed: Variant, id: int, p: Vector2i, stamp: int) -> void:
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
## map; true when it showed anything new.
func take(from: int, p: Vector2i, data: PackedByteArray) -> bool:
	if minimap == null or data.is_empty() or data.size() > Teams.MAP_PIECE_MOST:
		return false
	var px: int = minimap.PIECE_PX
	var raw := data.decompress(px * px * 4, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != px * px * 4:
		return false
	var theirs := Image.create_from_data(px, px, false, Image.FORMAT_RGBA8, raw)
	var per: int = minimap.REGION / minimap.PIECE
	var rk := Vector2i(floori(p.x / float(per)), floori(p.y / float(per)))
	if not minimap.regions.has(rk) and theirs.is_invisible():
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
	img.blit_rect(theirs, Rect2i(0, 0, px, px), at)
	r.dirty = true
	minimap.unsaved[rk] = true
	var stamp: int = minimap.stamps.get(p, 0)
	minimap.bump(p)
	# The teammate was passed this piece as it was: they have what it holds now too.
	if sent.has(from) and int(sent[from].get(p, -1)) == stamp:
		sent[from][p] = stamp + 1
	var g: Array = got.get(from, [0, 0.0])
	got[from] = [int(g[0]) + 1, Time.get_ticks_msec() / 1000.0]
	return true


## Tells the player of each teammate whose pieces stopped coming QUIET seconds ago.
func _tell_quiet(now: float) -> void:
	for id: int in got.keys():
		if now - float(got[id][1]) < QUIET:
			continue
		got.erase(id)
		var name := ""
		for m: Array in game.team.mates:
			if m[0] == id:
				name = str(m[1])
		if game.get("hud") != null:
			game.hud.toast(Lang.f("[map_added_by]", [name]))
