extends RefCounted
## Sky lanterns (an item with `sky_lantern.kind`, content/tools/sky_lantern; decision 403): let go from the hand or from the bag
## under the open sky (`let_go`, Protocol.SKY_LANTERN) one rises, is carried off by the wind and burns out. Its way
## (`at`) comes of where and when it was let go, its number and the wind of that moment alone, so the server tells it
## once (Session.lantern_flew) and every client near draws it alike (client/view/effects/sky_lantern_view.gd). Let go in the
## rain it gets wet, goes out and comes down in a few seconds.
##
## One with a written note put into it (its `storage`, as a bottle for the sea) comes down where the wind has carried it
## (WorldData.sky_post, saved with the world) as its `sky_lantern.lands_as`, whose slot's text keeps the note as a sealed bottle's
## does (SeaPost), and lies there `sky_lantern.lies_days` for whoever comes upon it. One without a note leaves nothing.
## A rule of the server: it takes the one acting as `who`.

const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The shapes a lantern may have (`sky_lantern.kind`), in the order of the pictures.
const FORMS: Array[String] = ["dome", "round", "box"]
## How long one burns (seconds), and over how many of the last it dies down.
const BURNS := 95.0
const DIES := 14.0
## One that got wet comes down within so many seconds of that; let go in the rain it is wet after WET_AFTER.
const WET_FALLS := 6.0
const WET_AFTER := 3.0
## How high over the feet it leaves the hands (world units).
const HANDS := 0.9
## How soon it climbs to its height (seconds: two thirds of it), and for how long the wind by the ground holds it back.
const CLIMB := 14.0
const LAZY := 7.0
## How fast it goes in still air and how much more in a wind of 1 (shares of its `sky_lantern.drift`), and the strongest wind it
## feels.
const STILL := 0.2
const BY_WIND := 2.0
const WIND_MOST := 1.6
## How far others see one let go (world units): told to those so near.
const SEEN := 48.0
## The most lanterns with a note one player has on their way or lying not yet come upon, and a world in all.
const OWN_MOST := 5
const MOST := 256
## How many columns round the place dry land is looked for.
const DRY := 12


## Whether item `id` is a sky lantern.
static func is_lantern(id: String) -> bool:
	return id != "" and Items.get_item(id).get("sky_lantern", {}).get("kind", "") != ""


## The slot of `who`'s bag the lantern in the hand in use is let go from: one with no note in it before one with; -1 for none.
static func held_slot(who) -> int:
	var hands: Array = who.in_hands()
	if who.active < 0 or who.active >= hands.size() or not is_lantern(str(hands[who.active])):
		return -1
	var found := -1
	var slots: Array = who.inventory.slots
	for i in slots.size():
		if slots[i] != null and slots[i][0] == hands[who.active]:
			if note_in(who.inventory.contents(i)).is_empty():
				return i
			if found < 0:
				found = i
	return found


## The things in lantern contents `held` (Inventory.contents).
static func _things(held: Variant) -> Array:
	return held.get("slots", []).filter(func(t: Variant) -> bool: return t is Array and not t.is_empty()) if held is Dictionary else []


## The written note in lantern contents `held`, [] for none.
static func note_in(held: Variant) -> Array:
	for t: Array in _things(held):
		if Notes.is_note(str(t[0])) and Notes.body_of(t) != "":
			return t
	return []


## Why `who` cannot let go the lantern in slot array `s` (with what it holds, `held`) where they stand in `world`: "" when
## they can, else a phrase key for the player.
static func why_not(who, s: Variant, held: Variant, world) -> String:
	if s == null or not is_lantern(s[0]):
		return "[sky_lantern_none]"
	var things := _things(held)
	if things.size() > 1 or things.size() == 1 and note_in(held).is_empty() or SeaPost.seal(held if held is Dictionary else {}).length() > Inventory.TEXT_MOST:
		return "[sky_lantern_holds_a_note]"
	var c := Vector3i((who.position / WorldData.CELL + Vector3(0.0, 0.01, 0.0)).floor())
	if world.roof_level(c.x, c.z) > c.y + 1:
		return "[sky_lantern_under_roof]"
	return ""


## `who` lets go the lantern in slot `i` of their bag (-1: the one in the hand in use). Returns its flight: [item, from
## (world units), wind (x east, y south, its strength the length), number, dye, wet]; [] when it does not go, with a
## word to the player.
static func let_go(who, i: int, world, clock) -> Array:
	var inv = who.inventory
	if i < 0:
		i = held_slot(who)
	var s: Variant = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not is_lantern(s[0]):
		return []
	var held: Variant = inv.contents(i)
	var why := why_not(who, s, held, world)
	if why != "":
		who.nag("lantern", why)
		return []
	var item := Items.get_item(s[0])
	var note := note_in(held)
	if not note.is_empty():
		var by := SeaPost._id(who)
		var own: int = world.sky_post.filter(func(e: Dictionary) -> bool: return int(e.by) == by).size()
		if own >= OWN_MOST or world.sky_post.size() >= MOST:
			who.nag("lantern", "[sky_lantern_too_many]")
			return []
	var wind: Vector2 = clock.wind_dir() * minf(clock.storm_wind, WIND_MOST)
	var flight := [str(item.id), who.position + Vector3(0.0, HANDS, 0.0), wind, Dice.below(1 << 16), Inventory.dye_of(s), falls_wet(clock)]
	if not note.is_empty():
		var wet: float = WET_AFTER if flight[5] else -1.0
		var ends := lasts(wet)
		var to := at(item, flight[1], wind, flight[3], ends, wet)
		var due: float = clock.now() + clock.days(ends)
		world.sky_post.append({"item": Items.get_item(item.sky_lantern.lands_as).id, "text": SeaPost.seal(held), "by": SeaPost._id(who),
			"x": floori(to.x / WorldData.CELL), "z": floori(to.z / WorldData.CELL), "due": due, "until": due + float(item.sky_lantern.lies_days)})
	inv.take_slot(i, 1)
	return flight


## Whether what falls from the sky of `clock` now puts a lantern out: rain or hail, not snow.
static func falls_wet(clock) -> bool:
	return clock.rain > 0.15 or clock.hail > 0.15


## The seconds a lantern is in the air that got wet at second `wet` (below 0: never).
static func lasts(wet: float) -> float:
	return BURNS if wet < 0.0 else minf(BURNS, wet + WET_FALLS)


## Where a lantern of `item` let go at `from` in `wind`, of number `number`, is `t` seconds later (world units); `wet` as in
## `lasts`.
static func at(item: Dictionary, from: Vector3, wind: Vector2, number: int, t: float, wet := -1.0) -> Vector3:
	var k := float(number % 1000) * 0.0131
	var high: float = float(item.sky_lantern.height) * (1.0 + 0.15 * sin(k * 5.0)) * (1.0 - exp(-t / CLIMB))
	if wet >= 0.0:
		high = lerpf(high, -HANDS, smoothstep(wet, wet + WET_FALLS, t))
	var run: float = float(item.sky_lantern.drift) * (t - LAZY * (1.0 - exp(-t / LAZY)))
	var blow := wind.length()
	var way := wind / blow if blow > 0.001 else Vector2.RIGHT.rotated(k)
	var side := (sin(t * 0.31 + k) - sin(k)) * 0.55 + (sin(t * 0.13 + k * 2.0) - sin(k * 2.0)) * 0.8
	var p := way * run * (STILL + BY_WIND * blow) + way.orthogonal() * side
	return from + Vector3(p.x, high + 0.05 * (sin(t * 1.7 + k) - sin(k)), p.y)


## Lays the lanterns with notes that have come down (WorldData.sky_post) where the land is made now, on dry ground near
## (`actions` tells it, ActionsGather.drops_changed), and forgets those nobody came upon in their time.
static func step(world, clock, actions) -> void:
	var now: float = clock.now()
	for k in range(world.sky_post.size() - 1, -1, -1):
		var e: Dictionary = world.sky_post[k]
		if float(e.due) > now:
			continue
		if float(e.until) <= now:
			world.sky_post.remove_at(k)
			continue
		var c = world.chunk_at(int(e.x), int(e.z))
		if c == null or not c.final:
			continue
		var spot: Variant = dry_near(world, int(e.x), int(e.z))
		world.sky_post.remove_at(k)
		if spot == null:
			continue
		if not world.add_drop(str(e.item), spot, Dice.angle(), {"n": 1, "text": str(e.text)}, float(e.until)).is_empty():
			actions.drops_changed.emit(WorldData.chunk_key(floori(spot.x / WorldData.CELL), floori(spot.z / WorldData.CELL)))


## The place on dry land nearest column (x, z) within DRY columns (world units), null for none.
static func dry_near(world, x: int, z: int) -> Variant:
	for r in DRY + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r or world.chunk_at(x + dx, z + dz) == null:
					continue
				var h: float = world.ground_height(x + dx + 0.5, z + dz + 0.5)
				if h > 0.0 and world.water_col(x + dx, z + dz) >> floori(h) & 1 == 0:
					return Vector3(x + dx + 0.5, h, z + dz + 0.5) * WorldData.CELL
	return null


## The lanterns with notes on their way (WorldData.sky_post) as world.json keeps them.
static func to_saved(world) -> Array:
	return world.sky_post.duplicate(true)


## The same saved (to_saved) back into `world`, checked.
static func from_saved(world, list: Variant) -> void:
	world.sky_post.clear()
	if not list is Array:
		return
	for e in list:
		if not e is Dictionary or not e.get("item") is String or not e.get("text") is String or world.sky_post.size() >= MOST:
			continue
		if not ["by", "x", "z", "due", "until"].all(func(f: String) -> bool: return (e.get(f) is int or e.get(f) is float) and is_finite(e[f])):
			continue
		if Items.has(e.item) and SeaPost.sealed(e.item):
			world.sky_post.append({"item": Items.get_item(e.item).id, "text": e.text.left(Inventory.TEXT_MOST), "by": int(e.by),
				"x": int(e.x), "z": int(e.z), "due": float(e.due), "until": float(e.until)})
