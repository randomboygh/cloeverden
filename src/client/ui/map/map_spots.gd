extends RefCounted
## What is marked on the whole map besides the player's markers, places, deposits, sacks, signs and names of the land, whose
## windows MapView fills itself: the things set down and the boats, the teammates, their sacks and markers, their calls and
## the bells, the crosses of the maps in the bag, the rare phenomena. `under` finds them by the pictures the map draws, `facts`
## says what the client knows of one (whose it is, how full, how long a fire burns on; of one out of the chunks it holds only
## what it is), `acts` what can be done with it from the map and `do` does it: what wants hands is walked up to first
## (Controls.do_at). A spot is {"kind", "cell" (its column), "title" (a key or a name), "picture", "own" (the title is a
## player's words)} and what its kind needs. `view` is the MapView.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const DeathWords := preload("res://src/client/common/death_words.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const Markers := preload("res://src/client/game/markers.gd")
const PlaceMarks := preload("res://src/client/game/place_marks.gd")
const TapWalk := preload("res://src/client/input/pilot/tap_walk.gd")
const TeamPage := preload("res://src/client/ui/people/team_page.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## The picture of a mark is taken by a finger this many pixels beside it.
const SLACK := 2.0
## What begins the kind of a thing's pin and name as the markers keep them (Markers.pin_place, rename_place).
const PIN := "thing "

var view


func _init(v) -> void:
	view = v


## What is marked under point `p` of the map, the topmost first.
func under(p: Vector2) -> Array:
	var out := []
	_people(p, out)
	_sky(p, out)
	_things(p, out)
	return out


## Whether point `p` is on box `box` of a map's picture.
func _on(box: Rect2, p: Vector2) -> bool:
	return box.grow(SLACK).has_point(p)


func _well() -> Rect2:
	return Rect2(Vector2.ZERO, view.well.size)


## A box `side` wide with its middle at column `cell`; `kept`: at the map's edge while beyond it.
func _box(cell: Vector2, side: float, kept := true) -> Rect2:
	var box := Rect2(view.point_of(cell) - Vector2(side, side) * 0.5, Vector2(side, side))
	if kept:
		box.position = box.position.clamp(Vector2.ZERO, view.well.size - box.size)
	return box


func _people(p: Vector2, out: Array) -> void:
	var map: Minimap = view.minimap
	var team = map.team
	if team != null and map.shows("mates"):
		for c: Array in team.calls:
			if _on(_box(Vector2(c[2]), 26.0), p):
				out.append({"kind": "call", "cell": c[2], "title": Lang.f("[calls_you_here]", [c[1]]), "own": true,
					"picture": UiStyle.icon("person"), "since": c[4]})
		for m: Array in team.mates:
			if _on(_box(Vector2(m[2]), 13.0), p):
				out.append({"kind": "mate", "cell": m[2], "title": m[1], "own": true, "picture": UiStyle.icon("person"), "id": m[0]})
	if team != null and map.shows("markers"):
		for m: Array in team.marks:
			var at: Vector2 = view.point_of(Vector2(m[2]))
			if _on(Rect2(at - Vector2(7, 16), Vector2(15, 17)), p):
				out.append({"kind": "mate_marker", "cell": m[2], "title": m[5] if m[5] != "" else "[marker]", "own": m[5] != "",
					"picture": Markers.pin_image(m[4], Markers.COLORS[m[3]][1]), "of": m[1], "mark": m})
	if team != null and map.shows("sacks"):
		for m: Array in team.sacks:
			if _on(_box(Vector2(m[2]), 20.0), p):
				out.append({"kind": "mate_sack", "cell": m[2], "title": Lang.f("[sack_of_s]", [m[1]]), "own": true,
					"picture": ItemIcons.picture("sack")})
	if map.shows("bells"):
		for c: Array in map.calls:
			if _on(_box(Vector2(c[0]), 14.0), p):
				out.append({"kind": "bell", "cell": c[0], "title": "[bell_rang_here]", "picture": UiStyle.icon("map_bell"), "since": c[2]})


func _sky(p: Vector2, out: Array) -> void:
	var map: Minimap = view.minimap
	if map.shows("treasure") and view.game != null and view.game.get("character") != null:
		var bag = view.game.character.inventory
		for s: Array in Treasure.spots_in(bag):
			if _on(_box(Vector2(s[1]), 11.0), p):
				var item: String = bag.slots[s[0]][0]
				out.append({"kind": "treasure", "cell": s[1], "title": "[treasure_cross]", "picture": ItemIcons.of_item(item)})
	if not map.shows("places"):
		return
	for m: Array in PlaceMarks.running(map.knowledge, map.calendar):
		var at: Vector2 = view.point_of(Vector2(m[1], m[2]))
		if _on(Rect2(at - Vector2(7, 16), Vector2(15, 17)), p):
			out.append({"kind": "phenomenon", "cell": Vector2i(m[1], m[2]), "title": m[0].title, "record": m[0],
				"picture": PlaceMarks.live_image(m[0].mark, true)})
	for c: Array in PlaceMarks.circles(map.calendar):
		if _on(_box(c[1], 11.0, false), p):
			out.append({"kind": "phenomenon", "cell": Vector2i(c[1]), "title": c[0].title, "record": c[0],
				"picture": PlaceMarks.live_image(c[0].get("mark", ""), true)})


## The things set down and the boats, the nearest to `p` first. One with words written is a sign (Minimap.sign_at).
func _things(p: Vector2, out: Array) -> void:
	var map: Minimap = view.minimap
	var found := []
	for m: Array in map.marks:
		if m[1] == Items.SACK or not map.shows(Minimap.kind_of_mark(m)):
			continue
		var tex: Texture2D = ItemIcons.of_item(m[1])
		var at: Vector2 = view.point_of(Vector2(m[0]))
		if tex == null or not Rect2(at - tex.get_size(), tex.get_size() * 2.0).grow(SLACK).has_point(p):
			if m.size() < 3 or not m[2]:
				continue
		if tex == null or not _on(Minimap.picture_box(at, tex, _well(), m.size() > 2 and m[2]), p):
			continue
		var s := {"kind": "boat" if m.size() > 2 else "thing", "cell": m[0], "title": Items.title(m[1]), "item": m[1], "picture": tex}
		if s.kind == "thing" and map.signs.any(func(w: Array) -> bool: return w[0] == m[0] and map.shows("signs")):
			continue
		found.append([at.distance_squared_to(p), s])
	if map.shows("land"):
		for c: Vector3i in map.banners:
			var foot: Vector2 = view.point_of(Vector2(c.x, c.z) + Vector2(0.5, 0.5))
			if not _on(Rect2(foot + Vector2(-2, -12), Vector2(12, 14)), p):
				continue
			var e := _thing_at(Vector2i(c.x + 1, c.z + 1))
			var item: String = e.get("item", "")
			found.append([foot.distance_squared_to(p), {"kind": "thing", "cell": Vector2i(c.x + 1, c.z + 1), "item": item,
				"title": Items.title(item) if item != "" else "[map_shows_land]", "picture": ItemIcons.of_item(item) if item != "" else UiStyle.icon("land")}])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	out.append_array(found.map(func(f: Array) -> Dictionary: return f[1]))


## The thing of the client's copy whose mark stands at column `at` (Minimap.set_marks), of item `item` ("" any); {} for one
## only earlier visits saw.
func _thing_at(at: Vector2i, item := "") -> Dictionary:
	if view.game == null:
		return {}
	var c := at - Vector2i.ONE
	for e: Dictionary in view.game.placed.in_chunk(WorldData.chunk_key(c.x, c.y)):
		if e.cell.x == c.x and e.cell.z == c.y and not Placed.is_light(e) and (item == "" or e.item == item):
			return e
	return {}


## The boat of spot `s` among those the server tells of, {} for one seen on an earlier visit.
func _boat_at(s: Dictionary) -> Dictionary:
	for v: Dictionary in view.game.boats.vessels.values() if view.game != null and view.game.boats != null else []:
		if v.item == s.item and Vector2i(floori(v.at.x / CELL), floori(v.at.z / CELL)) == s.cell:
			return v
	return {}


## Whether the client holds the land at column `c`, so knows what stands there as it is now.
func held(c: Vector2i) -> bool:
	return view.game != null and view.game.world != null and view.game.world.has_chunk(WorldData.chunk_key(c.x, c.y))


## What is known of spot `s`, a line each.
func facts(s: Dictionary) -> Array:
	match s.kind:
		"thing":
			return _thing_facts(s)
		"boat":
			var v := _boat_at(s)
			if v.is_empty():
				return [Lang.t("[seen_when_you_were_here]")]
			var out := _whose(v.by)
			var store: Dictionary = view.game.boats.store_of(v.id)
			if held(s.cell) and not store.is_empty():
				out.append(_full("[cargo_n_of_n]", store.items))
			return out
		"mate":
			var st: Array = view.game.team.stats_of(s.id)
			return [Lang.t("[in_your_team]")] + ([TeamPage.stats_text(st)] if not st.is_empty() else [])
		"mate_marker":
			return [Lang.f("[shown_by_s]", [s.of])]
		"mate_sack":
			return [Lang.t("[things_left_after_death]")]
		"call", "bell":
			return [_ago(Time.get_ticks_msec() / 1000.0 - s.since)]
		"treasure":
			return [Lang.t("[dig_here_with_a_shovel]")]
		"phenomenon":
			return [Lang.t(s.record.get("news", ""))] if s.record.get("news", "") != "" else []
	return []


static func _ago(seconds: float) -> String:
	return Lang.capital("[ago_now]") if seconds < 60.0 else Lang.f("[ago_minutes]", [int(seconds / 60.0)])


func _thing_facts(s: Dictionary) -> Array:
	var e := _thing_at(s.cell, s.item)
	if e.is_empty():
		return [Lang.t("[seen_when_you_were_here]")]
	var land = view.game.land
	var out := []
	if Placed.is_grave(e) and e.get("grave") is Dictionary:
		return Array(DeathWords.grave_text(e.grave).split("\n"))
	var claim: Dictionary = land.claim_of_post(e) if Items.get_item(e.item).get("claims", false) else {}
	if not claim.is_empty():
		out.append(Lang.t("[your_land]") if claim.by == land.me() else Lang.f("[land_n2]", [claim.get("name", "")]))
	elif e.has("by"):
		out = _whose(int(e.by))
	if not held(s.cell):
		return out
	if Placed.is_fire(e):
		if not e.lit:
			out.append(Lang.t("[the_fire_is_out]"))
		elif Items.get_item(e.item).fire.most > 0.0:
			var left := roundi(e.fuel)
			out.append(Lang.f("[burns_on_for]", [left / 60, left % 60]))
	if e.items != null and (Items.is_chest(e.item) or not e.items.is_empty()) and land.may_open(e):
		out.append(_full("[taken_n_of_n]", e.items))
	return out


static func _full(words: String, store) -> String:
	return Lang.f(words, [store.slots.filter(func(x) -> bool: return x != null).size(), store.slots.size()])


## Whose what player `by` set down is: the player's own, a teammate's by name, another's by the name their figure or their
## land has; nothing when it is not known.
func _whose(by: int) -> Array:
	var game = view.game
	if by <= 0:
		return []
	if by == game.land.me():
		return [Lang.t("[set_by_you]")]
	for m: Array in game.team.members():
		if m[0] == by:
			return [Lang.f("[owner_s]", [m[1]])]
	var name: String = game.others.name_of(by) if game.others != null else ""
	if name == "":
		name = game.land.name_of(by)
	return [Lang.f("[owner_s]", [name])] if name != "" else []


## What can be done with spot `s` from the map: [what (do), the icon, its words] each.
func acts(s: Dictionary) -> Array:
	match s.kind:
		"thing":
			var e := _thing_at(s.cell, s.item)
			if e.is_empty():
				return []
			if Items.get_item(e.item).get("claims", false):
				return [["land", "land", "[rights_and_colour]"]] if view.game.land.is_own_post(e) else []
			var store: bool = e.items != null and not Placed.is_fire(e)
			if _near(s.cell) and (not store or view.game.land.may_open(e)):
				var act: Array = view.game.gathering.act_of(_target(e))
				if act[1] != "" and act[1] != "[take_n2]" and act[2]:
					return [["tap", "chest" if store else "act_open" if act[1] in ["[open]", "[close_n2]"] else "act_take", Lang.capital(act[1])]]
		"boat":
			var v := _boat_at(s)
			if not v.is_empty() and _near(s.cell) and not view.game.boats.store_of(v.id).is_empty():
				return [["cargo", "chest", "[open_the_cargo]"]]
		"mate":
			return [["team", "team", "[about_the_team]"]]
		"mate_marker":
			return [["keep", "flag", "[keep_this_marker]"]]
	return []


## Whether what wants hands at column `c` can be walked up to and done at once.
func _near(c: Vector2i) -> bool:
	return held(c) and Vector2(c).distance_to(Vector2(view.minimap.player_cell)) <= TapWalk.MOST


static func _target(e: Dictionary) -> Dictionary:
	return {"prop": e, "at": (Vector3(e.cell) + Vector3(1.0, 0.5, 1.0)) * CELL}


## Does `what` (acts) with spot `s`. The map closes for what is done elsewhere.
func do(what: String, s: Dictionary) -> void:
	var game = view.game
	match what:
		"tap":
			var thing := _target(_thing_at(s.cell, s.item))
			view.close()
			game.controls.do_at(thing, game.controls.use_thing.bind(thing))
		"cargo":
			var v := _boat_at(s)
			view.close()
			game.controls.do_at({"vessel": v.id, "at": v.at}, func() -> void: game.hud.open_store(game.boats.store_of(v.id)))
		"land":
			var e := _thing_at(s.cell, s.item)
			view.close()
			game.hud.open_land(e)
		"team":
			view.close()
			game.hud.open_team()
		"keep":
			var m: Array = s.mark
			if view.markers.add(m[2], m[3], m[4], m[5]) >= 0:
				view.show_marker_at(m[2])


## The name and the pin of thing `s` as the markers keep them.
static func pin_of(s: Dictionary) -> Array:
	return [PIN + s.item, s.cell.x, s.cell.y]


## Forgets the names and the pins of things that stand no more where the client holds the land: taken while the player was away.
func forget_gone() -> void:
	var markers: Markers = view.markers
	if markers == null:
		return
	for key: String in markers.place_edits.keys() + markers.place_pins.keys():
		if key.begins_with(PIN):
			var p := pin_at(key)
			if held(Vector2i(p[1], p[2])) and _thing_at(Vector2i(p[1], p[2]), item_of(p)).is_empty():
				markers.forget_place(p)


## The pin key `key` (Markers.place_key) is of.
static func pin_at(key: String) -> Array:
	var at := key.trim_prefix(PIN).split(" ")
	return [PIN + at[0], int(at[1]), int(at[2])]


static func is_pin(p: Array) -> bool:
	return str(p[0]).begins_with(PIN)


static func item_of(p: Array) -> String:
	return str(p[0]).trim_prefix(PIN)


# --- The bare ground -----------------------------------------------------------------------

## What is known of the ground at column `c`: the land it is in, how high it is, whose it is; only of what was explored.
func ground(c: Vector2i) -> Array:
	var out := []
	var game = view.game
	if game == null or game.get("world") == null:
		return out
	if not view.minimap.knows(c):
		return [Lang.t("[not_explored_yet]")]
	var said: Array[String] = []
	var land: String = Biomes.of(game.gen.biome_of(c.x, c.y)).get("title", "") if game.get("gen") != null else ""
	if land != "":
		said.append(Lang.t(land))
	if held(c):
		said.append(Lang.f("[height_lv]", [game.world.surface_y(c.x, c.y)]))
	if not said.is_empty():
		out.append(" · ".join(said))
	var claim := claim_at(c)
	if not claim.is_empty():
		out.append(Lang.t("[your_land]") if claim.by == game.land.me() else Lang.f("[land_n2]", [claim.get("name", "")]))
	return out


## The claim that holds column `c`, {} for none.
func claim_at(c: Vector2i) -> Dictionary:
	return view.game.land.claim_of(Vector2i(floori(c.x / float(Territory.SQUARE)), floori(c.y / float(Territory.SQUARE)))) if view.game != null else {}
