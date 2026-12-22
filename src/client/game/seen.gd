extends RefCounted
## What the player saw of others in a server's world on earlier visits: the things set down, the land claimed and the
## boats, each as it stood when the player was last near. A server tells of a stranger's only with its chunk
## (docs/systems/network/server.md «The far land»), so on joining it says nothing of the house the player found
## yesterday, and only this remembers it. It is for the maps alone (Minimap.seen): nothing of it stands in the world.
## Once a chunk is told whole on this visit (Protocol.SEEN, take_told) the client's own copies (RemotePlaced, Land,
## Boats) know it better, and what was remembered of it goes. Kept with the player's map (MapKeeper: pack, take); empty
## in a world of one's own, where everything is told. The player's own things are never here, as they are told
## wherever they are; a teammate's, told the same way, are remembered but not drawn (`_ours`). `game` is the Main node.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Territory := preload("res://src/shared/game/territory.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Vessels := preload("res://src/shared/game/vessels.gd")

## The most kept of each: what the player has not come by for the longest goes first.
const THINGS_MOST := 4096
const SQUARES_MOST := 8192
const BOATS_MOST := 256
## Whose a thing without an owner is here (one of the start's camp, or of a very old save).
const NOBODY := Vessels.NOBODY
## Squares along the side of a chunk.
const SIDE := WorldData.CHUNK / Territory.SQUARE

var game
## Remembered of earlier visits, by chunk: the things [[item, cell, whose, a sign's words]…], the squares of land
## {square: claim} and the boats {boat: [item, where in world units, whose]}.
var things := {}
var land := {}
var boats := {}
## The claims of that land and of what was seen since: {claim: [whose, the colour picked, the cell of its post]}.
var claims := {}
## Seen on this visit, for the next ones: the same of the chunks told whole, but the boats, which are few (pack).
var _things_now := {}
var _land_now := {}
var _told := {}
## The chunks told whole that changed since they were looked at (step).
var _due := {}
## What the maps draw of `things`: all of it (shown, null when it is to be laid anew) and by chunk.
var _shown: Variant = null
var _drawn := {}
## The numbers that are the player's own (0, what single player left in the world, is the host's: Session.owners), and
## those with their team's.
var _own := {}
var _ours := {}

## What is remembered changed: the maps are to be drawn again.
signal changed


func _init(g = null) -> void:
	game = g


## Listens to what the server tells of the things and the land from now on.
func watch() -> void:
	game.placed.added.connect(_on_thing)
	game.placed.removed.connect(_on_thing)
	game.placed.renewed.connect(_on_renewed)
	var copy: Territory = game.land.copy
	copy.squares_changed.connect(_on_squares)
	game.team.changed.connect(_on_team)
	_own = {game.land.me(): true}
	if game.link.hosted != null:
		_own[0] = true
	_on_team()


## The server has told all that is in chunk `key` by now: what was remembered there goes.
func take_told(key: Vector2i) -> void:
	_told[key] = true
	_due[key] = true
	var had := things.erase(key)
	had = land.erase(key) or had
	had = boats.erase(key) or had
	if had:
		_drawn.erase(key)
		_shown = null
		changed.emit()


## A frame of play: one chunk of those that changed is looked at, so a save has little left to look at.
func step() -> void:
	for key: Vector2i in _due:
		_look(key)
		_due.erase(key)
		return


## What the maps draw of the things remembered, but the player's own and their team's: the marks [[column, item]…],
## the signs [[column, words]…] and the banners' cells (Array[Vector3i]), each as Minimap.set_marks makes them.
func shown() -> Array:
	if _shown == null:
		var banners: Array[Vector3i] = []
		_shown = [[], [], banners]
		for key: Vector2i in things:
			if not _drawn.has(key):
				_drawn[key] = _draw_of(things[key])
			for i in 3:
				_shown[i].append_array(_drawn[key][i])
	return _shown


## The boats remembered to draw: [[item, where in world units]…]. One the server tells of now (`now`, Boats.vessels) is
## not among them, nor one of the player's team.
func boats_left(now: Dictionary) -> Array:
	var out := []
	for key: Vector2i in boats:
		for id: int in boats[key]:
			var b: Array = boats[key][id]
			if not now.has(id) and not _ours.has(b[2]):
				out.append([b[0], b[1]])
	return out


## The claim remembered to hold square `sq`, 0 for none.
func claim_on(sq: Vector2i) -> int:
	return land.get(_chunk_of(sq * Territory.SQUARE), {}).get(sq, 0)


## The colour of the land remembered round claim `id` (a number, Territory.color_of); -1 for a claim not known and for
## the player's own or their team's, which is told wherever it is.
func color_of(id: int) -> int:
	var c: Array = claims.get(id, [])
	return -1 if c.is_empty() or _ours.has(c[0]) else c[1]


## The colour of the land remembered at cell `c`, within its claim's levels (Territory.claim_at); -1 for none.
func color_at(c: Vector3i) -> int:
	var id := claim_on(Territory.square_of(c))
	if id == 0 or absi(c.y - claims[id][2].y) > Territory.LEVELS:
		return -1
	return color_of(id)


# --- Kept between the visits (MapKeeper) ---------------------------------------------------------

## All of it for the file: what is remembered still, then what was seen on this visit, the newest last; {} for nothing.
func pack() -> Dictionary:
	for key: Vector2i in _due:
		_look(key)
	_due.clear()
	var land_all := _newest(land.merged(_land_now), SQUARES_MOST)
	var copy: Territory = game.land.copy
	for id: int in copy.claims:
		if claims.has(id):
			_note_claim(id, copy)
	var known := {}
	for key: Vector2i in land_all:
		for id: int in land_all[key].values():
			known[id] = claims[id]
	var out := {"things": _newest(things.merged(_things_now), THINGS_MOST), "land": land_all, "claims": known,
		"boats": _newest(_boats_all(), BOATS_MOST)}
	return out if out.values().any(func(d: Dictionary) -> bool: return not d.is_empty()) else {}


## Takes what the earlier visits left (pack, read from a file: every word of it is checked).
func take(d: Dictionary) -> void:
	things.clear()
	land.clear()
	claims.clear()
	boats.clear()
	_drawn.clear()
	_shown = null
	for key: Variant in _dict(d, "things"):
		var good := []
		for t: Variant in _list(d.things[key]):
			if t is Array and t.size() >= 3 and t[0] is String and t[1] is Vector3i and t[2] is int and _item(t[0]) != "":
				var one := [_item(t[0]), t[1], t[2]]
				if t.size() > 3 and t[3] is String and Placed.is_sign({"item": one[0]}):
					one.append(Placed.sign_text(one[0], t[3]))
				good.append(one)
		if key is Vector2i and not good.is_empty():
			things[key] = good
	for id: Variant in _dict(d, "claims"):
		var c: Variant = d.claims[id]
		if id is int and c is Array and c.size() == 3 and c[0] is int and c[1] is int and c[2] is Vector3i:
			claims[id] = [c[0], clampi(c[1], 0, Territory.COLORS - 1), c[2]]
	for key: Variant in _dict(d, "land"):
		var good := {}
		for sq: Variant in _dict(d.land, key):
			if sq is Vector2i and d.land[key][sq] is int and claims.has(d.land[key][sq]):
				good[sq] = d.land[key][sq]
		if key is Vector2i and not good.is_empty():
			land[key] = good
	for key: Variant in _dict(d, "boats"):
		var good := {}
		for id: Variant in _dict(d.boats, key):
			var b: Variant = d.boats[key][id]
			if id is int and b is Array and b.size() == 3 and b[0] is String and b[1] is Vector3 and b[1].is_finite() \
					and b[2] is int and _item(b[0]) != "":
				good[id] = [_item(b[0]), b[1], b[2]]
		if key is Vector2i and not good.is_empty():
			boats[key] = good
	changed.emit()


## Item `id` of a file by its name now, "" for one that is not in this world.
static func _item(id: String) -> String:
	var now := Items.canon(id)
	return now if Items.has(now) else ""


static func _dict(d: Dictionary, key: Variant) -> Dictionary:
	var v: Variant = d.get(key)
	return v if v is Dictionary else {}


static func _list(v: Variant) -> Array:
	return v if v is Array else []


## The chunks of `all` ({chunk: what is there}) from the last back, while there are no more than `most` things in them.
static func _newest(all: Dictionary, most: int) -> Dictionary:
	var n := 0
	for key: Vector2i in all:
		n += all[key].size()
	if n <= most:
		return all
	var out := all.duplicate()
	for key: Vector2i in all:
		if n <= most:
			break
		n -= all[key].size()
		out.erase(key)
	return out


## The boats for the file, by the chunk each lies in: those remembered still and those told of on this visit that lie
## where the player has been.
func _boats_all() -> Dictionary:
	var now: Dictionary = game.boats.vessels if game.boats != null else {}
	var out := {}
	for key: Vector2i in boats:
		for id: int in boats[key]:
			if not now.has(id):
				_put_boat(out, key, id, boats[key][id])
	for id: int in now:
		var v: Dictionary = now[id]
		var key := _chunk_of(Vector2i(floori(v.at.x / WorldData.CELL), floori(v.at.z / WorldData.CELL)))
		if _told.has(key) and not _own.has(v.by):
			_put_boat(out, key, id, [v.item, v.at, v.by])
	return out


static func _put_boat(out: Dictionary, key: Vector2i, id: int, b: Array) -> void:
	if not out.has(key):
		out[key] = {}
	out[key][id] = b


# --- What the server tells of on this visit ------------------------------------------------------

func _on_thing(e: Dictionary) -> void:
	var key := _chunk_of(Vector2i(e.cell.x, e.cell.z))
	if _told.has(key):
		_due[key] = true


func _on_renewed(e: Dictionary, _whose: bool) -> void:
	_on_thing(e)


func _on_squares(list: Array) -> void:
	for e: Array in list:
		var key := _chunk_of(e[0] * Territory.SQUARE)
		if _told.has(key):
			_due[key] = true


## The player's team changed: what is remembered of the ones in it is told by the server now.
func _on_team() -> void:
	var now := _own.duplicate()
	for m: Array in game.team.members():
		now[m[0]] = true
	if now == _ours:
		return
	_ours = now
	_drawn.clear()
	_shown = null
	if not (things.is_empty() and land.is_empty() and boats.is_empty()):
		changed.emit()


## What is in chunk `key`, told whole, as the client's copies have it now: not the lights nor what is the player's own.
func _look(key: Vector2i) -> void:
	var here := []
	for e: Dictionary in game.placed.in_chunk(key):
		var by := int(e.get("by", NOBODY))
		if Placed.is_light(e) or _own.has(by):
			continue
		var one := [e.item, e.cell, by]
		if Placed.is_sign(e) and e.get("text", "") != "":
			one.append(e.text)
		here.append(one)
	_put(_things_now, key, here)
	var copy: Territory = game.land.copy
	var squares := {}
	if not copy.squares.is_empty():
		for z in SIDE:
			for x in SIDE:
				var sq := key * SIDE + Vector2i(x, z)
				var id: int = copy.squares.get(sq, 0)
				if copy.claims.has(id) and not _own.has(copy.claims[id].by):
					squares[sq] = id
					_note_claim(id, copy)
	_put(_land_now, key, squares)


## Claim `id` as `copy` of the land has it now.
func _note_claim(id: int, copy: Territory) -> void:
	var claim: Dictionary = copy.claims[id]
	claims[id] = [claim.by, copy.color_of(claim.by), claim.center]


## Puts `what` of chunk `key` into `store` as its newest, nothing when it is empty.
static func _put(store: Dictionary, key: Vector2i, what: Variant) -> void:
	store.erase(key)
	if not what.is_empty():
		store[key] = what


## What the maps draw of the things `list` of a chunk (shown).
func _draw_of(list: Array) -> Array:
	var marks := []
	var signs := []
	var banners: Array[Vector3i] = []
	for t: Array in list:
		if _ours.has(t[2]):
			continue
		var at := Vector2i(t[1].x + 1, t[1].z + 1)
		if t.size() > 3 and t[3] != "":
			signs.append([at, t[3]])
		if Items.get_item(t[0]).get("banner", false):
			banners.append(t[1])
		else:
			marks.append([at, t[0]])
	return [marks, signs, banners]


## The chunk column `c` is in.
static func _chunk_of(c: Vector2i) -> Vector2i:
	return WorldData.chunk_key(c.x, c.y)
