extends RefCounted
## Zip lines (backlog 2аг line 13, decision 401; the user's picks 2026-12-29): two posts and a rope between them, over a
## gorge or down a mountain. With the rope in the hand a tap on a post ties its end there (`tied`); the rope runs out behind
## the player, and a tap on the second post strings it (string), the rope out of the bag. With an end tied a rope arrow shot
## from a bow (an item with `sticks_as`) carries the other end over: stuck in the ground with the way clear it holds the rope
## (stuck); fallen short, it lies there with the rope and has to be walked to. The ropes are kept by the posts
## themselves (`zip` of their records, Placed), so they are saved and told with them.
## A tap on a post of a strung line rides it (ride), whoever it is: down by itself, on the level and a little up hand over
## hand, slower than walking; one at a time (ZipLine has the numbers). The one who rides is where the line has them, whatever
## their game says (Character.carry_to), and so is a player on their back (Carries). A jump lets go (ZIP_OFF): they fall as
## from any height. Nobody takes a rope off while it is ridden, nor a post under a rope (Placed.take_up, move). A rule of the
## server: it takes the one acting as `who` and tells what changed by `changed`.

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")

const CELL := WorldData.CELL
## Seconds between two looks at the posts whose other end is gone.
const LOOK_EVERY := 2.0

## What players `ids` are told of it changed: their ZIP event is due.
signal changed(ids: Array)

## The things set down (Placed).
var placed
## The rope ends tied, not strung yet: player id -> [the post's tip (ZipLine.tip), the rope's item].
var tied := {}
var _look := 0.0


## `who` taps post `e` with what is in their hand: ties the rope there, strings it from the post it is tied to, unties it,
## or rides the line. Whether anything was done.
func tap(who, e: Dictionary) -> bool:
	if not ZipLine.is_post(e) or not who.zip.is_empty():
		return false
	if tied.has(who.id):
		var first := _tied_to(who)
		if is_same(first, e):
			_untie(who)
			who.say("[rope_untied]")
			return true
		return string(who, first, e)
	var rope := _held(who)
	if ZipLine.is_strung(e):
		return ride(who, e)
	if rope == "":
		who.nag("zip", "[post_wants_a_rope]")
		return false
	if not placed.lets(who, e, "build") or not who.act("place"):
		return false
	tied[who.id] = [ZipLine.tip(e), rope]
	who.say("[rope_tied]")
	changed.emit([who.id])
	return true


## The rope `who` tied to post `a` is strung to post `b`, out of the bag. False, with a word, when it cannot be.
func string(who, a: Dictionary, b: Dictionary) -> bool:
	var rope: String = tied[who.id][1]
	var from := ZipLine.tip(a)
	var to := ZipLine.tip(b)
	var why := ""
	if ZipLine.is_strung(b) or ZipLine.is_strung(a):
		why = "[post_has_a_rope]"
	elif ZipLine.length(from, to) > ZipLine.rope_of(rope):
		why = "[rope_too_short]"
	elif not ZipLine.clear(placed.world, from, to):
		why = "[rope_way_blocked]"
	if why != "":
		who.nag("zip", why)
		return false
	if not placed.lets(who, a, "build") or not placed.lets(who, b, "build") or not who.act("place"):
		return false
	if who.inventory.remove(rope, 1) < 1:
		return false
	_join(a, b)
	_untie(who)
	who.say("[rope_strung]")
	return true


## Posts `a` and `b` hold one rope from now on, each turned with its front along it where it has the room.
func _join(a: Dictionary, b: Dictionary) -> void:
	var way := ZipLine.tip(b) - ZipLine.tip(a)
	placed.tie_line(a, way)
	placed.tie_line(b, -way)


## A rope arrow of `who` came down at `land` (world units), `arrow` its item: with the end of a rope tied to a post, its way
## clear and the rope long enough, it stands there holding the other end. Else it lies there with the rope, which came off
## the post, and has to be walked to. Whether it holds.
func stuck(who, arrow: String, land: Vector3) -> bool:
	var first := _tied_to(who)
	if first.is_empty():
		_lay(arrow, land)
		return false
	var rope: String = tied[who.id][1]
	var c := Vector3i((land / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	var stands: String = Items.get_item(Items.get_item(arrow).sticks_as).id
	var probe := {"item": stands, "cell": c, "turn": 0}
	var from := ZipLine.tip(first)
	var to := ZipLine.tip(probe)
	var holds: bool = placed.bare(c) and placed.world.is_solid(c.x, c.y - 1, c.z) and ZipLine.length(from, to) <= ZipLine.rope_of(rope) \
		and ZipLine.clear(placed.world, from, to) and placed.lets(who, probe, "build") and placed.lets(who, first, "build")
	_untie(who)
	if who.inventory.remove(rope, 1) < 1:
		holds = false
		rope = ""
	if not holds:
		if rope != "":
			_lay(rope, land)
		_lay(arrow, land)
		who.say("[rope_arrow_missed]")
		return false
	var e: Dictionary = placed.put(stands, c, {"by": who.id})
	_join(first, e)
	who.say("[rope_arrow_holds]")
	return true


## Whether `who` has the end of a rope tied to a post (a rope arrow is shot only then).
func ties(who) -> bool:
	return who.get("id") is int and not _tied_to(who).is_empty()


## `who` takes the rope off post `e` and its other end, into the bag; a rope arrow that held it comes along. False, with a
## word, while somebody rides it.
func take_off(who, e: Dictionary, players: Array) -> bool:
	if not ZipLine.is_post(e) or not ZipLine.is_strung(e):
		return false
	var other := other_end(e)
	if rider_of(e, players) != null:
		who.nag("zip", "[somebody_on_the_rope]")
		return false
	if not placed.lets(who, e, "build") or not who.act("place"):
		return false
	var rope := _rope_for(e)
	for end: Dictionary in [e, other]:
		if end.is_empty():
			continue
		var back := _arrow_of(end)
		if back != "":
			placed.take_away(end)
			Inventory.give_or_lay(who, back, 1)
		else:
			placed.tie_line(end, Vector3i.ZERO)
	if rope != "":
		Inventory.give_or_lay(who, rope, 1)
	return true


## `who` takes hold of the rope at post `e` and rides it to the other one. False, with a word, when they cannot.
func ride(who, e: Dictionary) -> bool:
	var other := other_end(e)
	if other.is_empty() or not _able(who):
		return false
	var a := ZipLine.tip(e)
	var b := ZipLine.tip(other)
	var why := ""
	if rider_of(e, _players) != null:
		why = "[somebody_on_the_rope]"
	elif ZipLine.slope(a, b) > ZipLine.CLIMB_MOST:
		why = "[rope_too_steep]"
	elif not ZipLine.clear(placed.world, a, b):
		why = "[rope_way_blocked]"
	if why != "":
		who.nag("zip", why)
		return false
	who.zip = ZipLine.start(a, b)
	_carry(who)
	changed.emit([who.id])
	return true


## `who` lets go of the rope where they hang. Whether they held one.
func let_go(who) -> bool:
	if who.zip.is_empty():
		return false
	who.zip = {}
	who.let_down()
	changed.emit([who.id])
	return true


## The players in the world, as the last step had them.
var _players: Array = []


## Every step: the riders go on along their lines and get off at the end; a rope tied comes off a post that is gone, or that
## its owner went too far from; a rope whose other post is gone falls to the ground.
func step(players: Array, delta: float) -> void:
	_players = players
	for who in players:
		if who.get("zip") == null:
			continue
		if who.get("id") is int and tied.has(who.id):
			_mind_tied(who)
		if who.zip.is_empty():
			continue
		if not _able(who) or not placed.posts.has(who.zip.from) or not placed.posts.has(who.zip.to):
			let_go(who)
		elif ZipLine.step(who.zip, delta):
			_get_off(who)
		else:
			_carry(who)
	_look += delta
	if _look >= LOOK_EVERY:
		_look = 0.0
		for tip: Vector3i in placed.posts.keys():
			var e: Dictionary = placed.posts.get(tip, {})
			if not e.is_empty() and ZipLine.is_strung(e) and other_end(e).is_empty():
				_fall(e)


## The post at the other end of the rope on post `e`, {} when it is gone or holds another rope.
func other_end(e: Dictionary) -> Dictionary:
	if not ZipLine.is_strung(e):
		return {}
	var other: Dictionary = placed.posts.get(ZipLine.tip(e) + e.zip, {})
	return other if not other.is_empty() and other.get("zip") == -e.zip else {}


## Who of `players` rides the rope on post `e`, null for nobody.
func rider_of(e: Dictionary, players: Array) -> Variant:
	var tip := ZipLine.tip(e)
	for p in players:
		if p.get("zip") is Dictionary and not p.zip.is_empty() and (p.zip.from == tip or p.zip.to == tip):
			return p
	return null


## Player `who` leaves the world: they let go, and the end they tied comes off.
func forget(who) -> void:
	if who.get("zip") is Dictionary and not who.zip.is_empty():
		let_go(who)
	if who.get("id") is int:
		tied.erase(who.id)


## What player `who` is told (Protocol.ZIP): [the tip their rope is tied to ([] none), their ride ([] none:
## [from, to, cells gone])].
func view(who) -> Array:
	return [[tied[who.id][0]] if tied.has(who.id) else [],
		[who.zip.from, who.zip.to, float(who.zip.d)] if not who.zip.is_empty() else []]


func _able(who) -> bool:
	return not who.is_dead() and not who.asleep() and who.vessel == 0 and who.riding == "" and who.steed == 0 and who.carried_by == 0


func _carry(who) -> void:
	who.carry_to(ZipLine.feet(placed.world, ZipLine.hands(placed.world, who.zip)))


## `who` came to the end of the line: they stand by the post there, on its near side where there is room for a body.
func _get_off(who) -> void:
	var r: Dictionary = who.zip
	var w = placed.world
	var mid := Vector3i((ZipLine.point(r.to) / CELL).floor())
	var e: Dictionary = placed.posts.get(r.to, {})
	var level: int = e.cell.y if not e.is_empty() else mid.y - 2
	var back := Vector2(r.from.x - r.to.x, r.from.z - r.to.z).normalized()
	var best := Vector3.INF
	var best_d := INF
	for z in range(-3, 4):
		for x in range(-3, 4):
			if maxi(absi(x), absi(z)) < 1:
				continue
			for y in [level, level + 1, level - 1]:
				var c := Vector3i(mid.x + x, y, mid.z + z)
				if not w.is_solid(c.x, c.y - 1, c.z) or w.blocks_body(c.x, c.y, c.z) or w.blocks_body(c.x, c.y + 1, c.z) \
						or w.blockers.has(c):
					continue
				# Two columns off the post on the side one came from is best.
				var d := Vector2(x, z).distance_to(back * 1.6) + absf(y - level)
				if d < best_d:
					best_d = d
					best = (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * CELL
				break
	if best.is_finite():
		who.carry_to(best)
	let_go(who)


## The end `who` tied comes off once the post is gone or strung, the rope is out of the bag, they are dead or farther
## than the rope is long.
func _mind_tied(who) -> void:
	var e := _tied_to(who)
	var rope: String = tied[who.id][1]
	if e.is_empty() or ZipLine.is_strung(e) or who.is_dead() or who.inventory.count(rope) == 0:
		_untie(who)
	elif ZipLine.point(ZipLine.tip(e)).distance_to(who.position) > (ZipLine.rope_of(rope) + 1) * CELL:
		_untie(who)
		who.say("[rope_came_off]")


func _tied_to(who) -> Dictionary:
	return placed.posts.get(tied[who.id][0], {}) if tied.has(who.id) else {}


func _untie(who) -> void:
	if tied.erase(who.id):
		changed.emit([who.id])


## The rope for a line `who` holds in the hand in use, "" for none.
static func _held(who) -> String:
	var id := str(who.held())
	return Items.get_item(id).id if ZipLine.rope_of(id) > 0 and who.inventory.count(id) > 0 else ""


## The shortest rope that spans the line on post `e`, "" when no mod has one.
static func _rope_for(e: Dictionary) -> String:
	var far := Vector3(e.zip).length() / ZipLine.CELL_VOXELS
	var best := ""
	for id: String in Items.IDS:
		var n := ZipLine.rope_of(id)
		if n >= far and (best == "" or n < ZipLine.rope_of(best)):
			best = id
	return best


## The rope arrow post `e` is one of, stuck in the ground; "" for a post that was built.
static func _arrow_of(e: Dictionary) -> String:
	var back := Placed.taken_down_as(e.item)
	return back if back != e.item else ""


## The rope on post `e`, its other post gone, falls to the ground at its foot, with the arrow that held it.
func _fall(e: Dictionary) -> void:
	var at := (Vector3(e.cell) + Vector3(0.5, 0.0, 0.5)) * CELL
	var rope := _rope_for(e)
	var arrow := _arrow_of(e)
	if arrow != "":
		placed.take_away(e)
		_lay(arrow, at)
	else:
		placed.tie_line(e, Vector3i.ZERO)
		at += Vector3(1.0, 0.0, 1.0) * CELL
	if rope != "":
		_lay(rope, at)


func _lay(id: String, at: Vector3) -> void:
	placed.world.add_drop(id, at, Dice.angle())
	placed.drops_changed.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
