extends RefCounted
## A bottle of one's own sent by sea (backlog 2о item 7): a bottle that `casts_to` (made by hand of an empty bottle
## corked with a branch) holds, put in by dragging as into a little chest (its `storage`), a written note (Notes) and
## at most one thing weighing at most its `cast_weight`. Thrown into the sea from the bag (`cast`, Protocol.SEA_CAST)
## while its thrower stands within REACH columns of the sea's water, it sails (WorldData.sea_post, saved with the
## world) and in the first storm (Clock.storm_wind from Storms.GALE) `sails_days` after it washes up (`step`) on the
## sea's sand (Storms.shore) near another player, the one who threw it never (the user's pick, so a stranger finds
## it), or near the one who threw it once `sails_home_days` have gone by with nobody else to bring it to (one player
## in the world, a lonely server). It lies there as its `casts_to` (`sea_post`, outside like the traveller's bottle)
## its `washed_days`; unpicked, the sea takes it back (`back`, from ActionsGather.expire_sacks) and it sails again.
## Opened in the bag (`open`, Protocol.OPEN through Treasure.open) it gives its `opens.to` (the empty bottle), the
## note and the thing.
##
## A sealed bottle keeps what it holds as its slot's text (so it goes onto the ground, into a chest and over the
## network as any text does): the note's item id, US, the note's text, then, for a thing, GS and the thing's id,
## quality, own text, maker's name, its wear (or its age) and the strokes a whetstone has ground off it joined by US
## (control marks no typed text keeps, Protocol.clean_text).
## A rule of the server: it takes the one acting as `who`; what changes is told by the bag's own signal.

const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Storms := preload("res://src/shared/game/nature/storms.gd")

const US := "\u001f"
const GS := "\u001d"
## How near the sea's water (columns each way) a bottle is thrown in, and how many columns out past the nearest of
## it one comes down (lands).
const REACH := 3
const OUT := 5
## The most bottles one player has at sea at once, and a world in all (a save is checked against it).
const OWN_MOST := 5
const MOST := 256
## Seconds between two looks for a bottle to wash up (step).
const LOOK_EVERY := 5.0
## How many columns round a player are tried for the sand a bottle washes up on, and how near the player
## (columns) it may not (out of sight, as the sea brought it while nobody looked).
const TRIES := 160
const NEAR := 10
const FAR := 40


## Whether item `id` is a bottle to send by sea (`casts_to`).
static func casts(id: String) -> bool:
	return id != "" and Items.get_item(id).get("casts_to", "") != ""


## Whether item `id` is a sealed bottle from the sea (`sea_post`).
static func sealed(id: String) -> bool:
	return id != "" and Items.get_item(id).get("sea_post", false)


## Whether column (x, z) of world `w` is the sea's water.
static func is_sea(w, x: int, z: int) -> bool:
	return w.sea(x, w.sea_level, z) or w.sea(x, w.sea_level - 1, z)


## Whether column (x, z) of world `w` is within REACH columns of the sea's water.
static func by_sea(w, x: int, z: int) -> bool:
	return water_near(w, x, z) != null


## The column of the sea's water nearest column (x, z) within REACH, null for none.
static func water_near(w, x: int, z: int) -> Variant:
	var best = null
	var best_d := 1 << 30
	for dz in range(-REACH, REACH + 1):
		for dx in range(-REACH, REACH + 1):
			if dx * dx + dz * dz < best_d and is_sea(w, x + dx, z + dz):
				best_d = dx * dx + dz * dz
				best = Vector2i(x + dx, z + dz)
	return best


## The column a bottle thrown from column (x, z) comes down in, null away from the sea: from the water nearest up to
## OUT columns out the way, of the eight round it, where the sea is the most open (it and the ways beside it), of
## equals the one nearest `ahead`, the way the thrower faces. So one standing in the surf throws it out to sea, never
## back onto the shore.
static func lands(w, x: int, z: int, ahead := Vector2.ZERO) -> Variant:
	var near = water_near(w, x, z)
	if near == null:
		return null
	var wet := PackedInt32Array()
	var ends: Array[Vector2i] = []
	for k in 8:
		var way := Vector2.RIGHT.rotated(k * TAU / 8.0)
		wet.append(0)
		ends.append(near)
		for d in range(1, OUT + 1):
			var c: Vector2i = near + Vector2i((way * d).round())
			if is_sea(w, c.x, c.y):
				wet[k] += 1
				ends[k] = c
	var best := 0
	var most := -INF
	for k in 8:
		var open := wet[k] + (wet[(k + 7) % 8] + wet[(k + 1) % 8]) * 0.5
		open += Vector2.RIGHT.rotated(k * TAU / 8.0).dot(ahead.normalized()) * 0.25
		if open > most:
			most = open
			best = k
	return ends[best]


## Why the bottle in slot array `s` (with what it holds, `held`: its to_dict contents or null) cannot be thrown:
## "" when it can, else a phrase key for the player. It must hold one written note and at most one other thing,
## one of it, no heavier than its `cast_weight`.
static func why_not(s, held: Variant) -> String:
	if s == null or not casts(s[0]):
		return "[bottle_holds_a_note]"
	var notes := 0
	var things := 0
	if held is Dictionary:
		for t in held.get("slots", []):
			if not t is Array or t.is_empty():
				continue
			if Notes.is_note(str(t[0])) and Notes.body_of(t) != "":
				notes += 1
			elif int(t[1]) > 1 or Inventory.held(t) != null or Items.weight(str(t[0])) > float(Items.get_item(s[0]).get("cast_weight", 0.5)) \
					or sealed(str(t[0])) or casts(str(t[0])):
				return "[bottle_holds_one_small_thing]"
			else:
				things += 1
	if notes != 1:
		return "[bottle_holds_a_note]"
	# A slot keeps no longer text: a book of so many letters would be cut off (Inventory.TEXT_MOST).
	if things > 1 or seal(held).length() > Inventory.TEXT_MOST:
		return "[bottle_holds_one_small_thing]"
	return ""


## The text a sealed bottle keeps for what bottle contents `held` hold (why_not says they may go): see above.
static func seal(held: Dictionary) -> String:
	var note := ""
	var thing := ""
	for t in held.get("slots", []):
		if not t is Array or t.is_empty():
			continue
		var id := str(t[0])
		if Notes.is_note(id):
			note = Items.get_item(id).id + US + Inventory.text_of(t)
		else:
			var text := Inventory.text_of(t)
			thing = US.join(PackedStringArray([Items.get_item(id).id, str(Inventory.quality(t)), Marks.own(text), Marks.maker(text),
				str(Inventory.worn_of(t)), str(Inventory.ground_of(t))]))
	return note if thing == "" else note + GS + thing


## Sealed bottle text `text` with player `to` for the writer of its note where one of the numbers `from` is (Notes).
static func signed_anew(text: String, from: Array, to: int) -> String:
	var parts := text.split(GS)
	var n := parts[0].split(US)
	if n.size() == 2:
		parts[0] = n[0] + US + Notes.signed_anew(n[1], from, to)
	return GS.join(parts)


## What sealed bottle text `text` holds: {"note": [id, text] or [], "thing": [id, quality, text] or []}; a part
## that does not read (an item the game no longer has) is left out. After its text the thing has its wear.
static func unseal(text: String) -> Dictionary:
	var out := {"note": [], "thing": []}
	# The first GS parts the note from the thing: a written book's own text has GS and US in it too (Books).
	var parts := text.split(GS, true, 1)
	var n := parts[0].split(US)
	if n.size() == 2 and Items.has(n[0]) and Notes.is_note(n[0]):
		var words := Notes.clean_text(n[0], n[1])
		if words != "":
			out.note = [Items.get_item(n[0]).id, words]
	if parts.size() == 2:
		var t := parts[1].split(US)
		var last := t.size() - 1
		# After its own text come its maker, its wear and what is ground off it, two numbers. A bottle sealed before the
		# whetstone ends with the maker: what was in it is whole.
		var maker := last - 2 if last >= 5 and t[last].is_valid_int() and t[last - 1].is_valid_int() else last
		if maker >= 3 and Items.has(t[0]) and t[1].is_valid_int():
			var id: String = Items.get_item(t[0]).id
			var ground := t[last].to_int() if maker < last else 0
			out.thing = [id, clampi(t[1].to_int(), Inventory.MIN_QUALITY, Inventory.MAX_QUALITY),
				Marks.join(id, US.join(t.slice(2, maker)), t[maker], ground), t[last - 1].to_int() if maker < last else 0]
	return out


## `who` throws the bottle in slot `i` of their bag into the sea: it goes from the bag and sails (WorldData.sea_post)
## from `clock`'s now. False, with a word to the player, when it holds what may not go (why_not), they stand away
## from the sea, or they have OWN_MOST bottles at sea already (the world MOST).
static func cast(who, i: int, world, clock) -> bool:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not casts(s[0]):
		return false
	var why := why_not(s, inv.contents(i))
	if why != "":
		who.nag("bottle", why)
		return false
	var col := Vector2i(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	if not by_sea(world, col.x, col.y):
		who.nag("bottle", "[come_to_the_sea_to_throw]")
		return false
	var by := _id(who)
	var own := 0
	for e: Dictionary in world.sea_post:
		if int(e.by) == by:
			own += 1
	if own >= OWN_MOST or world.sea_post.size() >= MOST:
		who.nag("bottle", "[too_many_bottles_at_sea]")
		return false
	var item := Items.get_item(s[0])
	var now: float = clock.now()
	world.sea_post.append({"item": Items.get_item(item.casts_to).id, "text": seal(inv.contents(i)), "by": by,
		"due": now + float(item.get("sails_days", 3.0)), "home": now + float(item.get("sails_home_days", 20.0))})
	inv.take_slot(i, 1)
	who.say("[the_sea_took_the_bottle]")
	return true


## Washes up one bottle at sea whose day has come (WorldData.sea_post) while a storm blows (`clock`): near a player
## of `players` other than the one who threw it, or near that one once its `home` day is past and no one else is
## in the world; on the sand (Storms.shore) of a chunk made round them, NEAR..FAR columns off. `actions` lays it
## (ActionsGather.drops_changed). True if one came.
static func step(world, clock, players: Array, actions) -> bool:
	if world.sea_post.is_empty() or clock.storm_wind < Storms.GALE or players.is_empty():
		return false
	var now: float = clock.now()
	for k in world.sea_post.size():
		var e: Dictionary = world.sea_post[k]
		if float(e.due) > now:
			continue
		var to := []
		for p in players:
			if _id(p) != int(e.by) and not p.is_dead():
				to.append(p)
		if to.is_empty() and float(e.home) <= now:
			for p in players:
				if _id(p) == int(e.by) and not p.is_dead():
					to.append(p)
		if to.is_empty():
			continue
		var p = to[Dice.below(to.size())]
		var at = shore_near(world, p.position)
		if at == null:
			continue
		var key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
		var until := now + float(Items.get_item(str(e.item)).get("washed_days", 6.0))
		if world.add_drop(str(e.item), at, Dice.angle(), {"n": 1, "text": str(e.text)}, until).is_empty():
			continue
		world.sea_post.remove_at(k)
		actions.drops_changed.emit(key)
		return true
	return false


## A spot on the sea's sand (Storms.shore) NEAR..FAR columns from world point `from`, in a chunk made, null for none.
static func shore_near(world, from: Vector3) -> Variant:
	var cx := floori(from.x / WorldData.CELL)
	var cz := floori(from.z / WorldData.CELL)
	for t in TRIES:
		var a := Dice.angle()
		var d := Dice.between(float(NEAR), float(FAR))
		var x := cx + roundi(cos(a) * d)
		var z := cz + roundi(sin(a) * d)
		var c = world.chunk_at(x, z)
		if c == null or not c.final or not Storms.shore(world, x, z):
			continue
		return Vector3(x + Dice.between(0.2, 0.8), world.surface_y(x, z), z + Dice.between(0.2, 0.8)) * WorldData.CELL
	return null


## The sea takes back sealed bottle `d` lying on the ground unpicked (ActionsGather.expire_sacks; not a sky lantern come down, SkyLanterns): it sails again
## from `now`, to wash up near someone (anyone but who threw it, as before) in its `sails_days`.
static func back(world, d: Array, now: float) -> void:
	if not sealed(str(d[0])) or Items.get_item(str(d[0])).get("sky_post", false) or world.sea_post.size() >= MOST or not d[3] is Dictionary:
		return
	var text := str(d[3].get("text", ""))
	if text == "":
		return
	var note: Array = unseal(text).note
	var by: int = int(Notes.read(str(note[1])).by) if not note.is_empty() else 0
	world.sea_post.append({"item": str(d[0]), "text": text, "by": by, "due": now + 3.0, "home": now + 3.0})


## Opens the sealed bottle in slot `i` of the bag of `who`: it goes, and its `opens.to` (the empty bottle), the note
## and the thing in it come in its place. False when the slot holds none or the bag lacks the room.
static func open(who, i: int) -> bool:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not sealed(s[0]):
		return false
	var inside := unseal(Inventory.text_of(s))
	var gives: Dictionary = Items.get_item(s[0]).get("opens", {}).get("to", {})
	var need := gives.size() + (0 if inside.note.is_empty() else 1) + (0 if inside.thing.is_empty() else 1)
	var free := 0
	for k in inv.slots.size():
		if inv.slots[k] == null:
			free += 1
	if free + 1 < need:
		who.nag("full", "[the_bag_is_full]")
		return false
	var id: String = s[0]
	inv.take_slot(i, 1)
	for give: String in gives:
		Inventory.give_or_lay(who, Items.get_item(give).id, int(gives[give]))
	if not inside.note.is_empty():
		Inventory.give_or_lay(who, inside.note[0], 1, 0, Inventory.NORMAL, inside.note[1])
	if not inside.thing.is_empty():
		Inventory.give_or_lay(who, inside.thing[0], 1, inside.thing[3], inside.thing[1], inside.thing[2])
	who.say(Lang.line("[opened_s]", [Items.title(id)]))
	return true


## The bottles at sea (WorldData.sea_post) as world.json keeps them.
static func to_saved(world) -> Array:
	return world.sea_post.duplicate(true)


## The bottles at sea saved (to_saved) back into `world`, checked.
static func from_saved(world, list: Variant) -> void:
	world.sea_post.clear()
	if not list is Array:
		return
	for e in list:
		if e is Dictionary and e.get("item") is String and e.get("text") is String and (e.get("by") is int or e.get("by") is float) \
				and (e.get("due") is int or e.get("due") is float) and (e.get("home") is int or e.get("home") is float) \
				and Items.has(e.item) and sealed(e.item) and world.sea_post.size() < MOST:
			world.sea_post.append({"item": Items.get_item(e.item).id, "text": e.text.left(Inventory.TEXT_MOST), "by": int(e.by),
				"due": float(e.due), "home": float(e.home)})


static func _id(who) -> int:
	var id: Variant = who.get("id") if who != null else null
	return int(id) if id is int else 0
