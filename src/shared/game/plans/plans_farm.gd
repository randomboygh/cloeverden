extends "res://src/shared/game/plans/plans_blueprint.gd"
## The blueprint, part 5 (see plans.gd): the farming mode's marks drawn (mark) and the works done
## by its action button (farm).


## The columns of a farming stroke from `a` to `b`: «line» along the way the stroke went
## farthest, «square» the whole rectangle; none when too many.
static func farm_columns(square: bool, a: Vector3i, b: Vector3i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var w := absi(b.x - a.x) + 1
	var d := absi(b.z - a.z) + 1
	if square:
		if w * d > MAX_FLAT:
			return out
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				out.append(Vector2i(x, z))
		return out
	if maxi(w, d) > MAX_LINE:
		return out
	if w >= d:
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			out.append(Vector2i(x, a.z))
	else:
		for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
			out.append(Vector2i(a.x, z))
	return out


## The top ground cell of column `col` near level `y` (FARM_UP over, FARM_DOWN under):
## something solid with air over it; null for none.
static func surface(w, col: Vector2i, y: int) -> Variant:
	for at in range(mini(y + FARM_UP, w.size_y - 2), maxi(y - FARM_DOWN, 0) - 1, -1):
		if not w.in_bounds(col.x, at, col.y):
			return null
		var m: int = w.get_cell(col.x, at, col.y)
		if m != Mat.AIR and m != Mat.WATER and w.get_cell(col.x, at + 1, col.y) == Mat.AIR:
			return Vector3i(col.x, at, col.y)
	return null


## The mark work `work` leaves (WORK_MARKS; a mark to sow is SOW and `item`).
static func mark_of(work: String, item: String) -> String:
	return SOW + item if work == "sow" else WORK_MARKS.get(work, "")


## Whether work `work` (sowing `item`) could be done some day on ground cell `c`, by the
## rules over the world `actions`: «till» ground a hoe tills, «sow» where `item` grows
## (a crop's seeds on a bed, or on ground tilled first or sown wild), «water» a bed or a
## wild sowing, «reap» a crop (not a sapling).
static func mark_fits(actions, work: String, item: String, c: Vector3i) -> bool:
	match work:
		"till":
			return actions.can_till(c)
		"sow":
			return actions.plantable(item, c)
		"water":
			return actions.can_water(c)
		"reap":
			var crop: String = actions.crop_on(c)
			return crop != "" and not Plants.is_sapling(crop)
	return false


## The cells of a farming stroke from `a` to `b` (farm_columns), the ground of each
## column, sorted: {"fit": those the mark of `work` (sowing `item`) goes on, "blocked":
## those it cannot (nothing there to do, a block's ghost, where `who` may not build)}.
## The client shows the same before the stroke ends.
func farm_sort(actions, who, work: String, item: String, square: bool, a: Vector3i, b: Vector3i) -> Dictionary:
	var out := {"fit": [], "blocked": []}
	for col in farm_columns(square, a, b):
		var c: Variant = surface(actions.world, col, a.y)
		if c == null:
			out.blocked.append(Vector3i(col.x, a.y, col.y))
			continue
		var ok: bool = not (cells.has(c) and not is_mark(cells[c])) and mark_fits(actions, work, item, c) \
			and actions.territory_allows(who, c, "build")
		if ok:
			out.fit.append(c)
		else:
			out.blocked.append(c)
	return out


## Draws the marks of farming work `work` (one of WORKS; sowing what `who` holds) on the
## ground of a stroke from `a` to `b` (a «line», or a «square» filled), or takes the
## marks off its columns (`erase_it`); a mark takes the place of another one. How many
## cells changed.
func mark(actions, who, work: String, a: Vector3i, b: Vector3i, square: bool, erase_it := false) -> int:
	if not within_reach(who, a) or not within_reach(who, b):
		return 0
	var cols := farm_columns(square, a, b)
	if cols.is_empty():
		who.nag("plan_big", "[the_marking_is_too_big]")
		return 0
	if erase_it:
		var gone: Array = []
		for col in cols:
			for y in range(a.y - FARM_DOWN, a.y + FARM_UP + 1):
				var c := Vector3i(col.x, y, col.y)
				if cells.has(c) and is_mark(cells[c]):
					gone.append(c)
		return erase(actions, who, gone)
	var item: String = who.held() if work == "sow" else ""
	if work == "sow" and not is_seed(item):
		who.nag("no_seed", "[choose_what_to_plant]")
		return 0
	var value := mark_of(work, item)
	if value == "":
		return 0
	var added: Array = []
	for c: Vector3i in farm_sort(actions, who, work, item, square, a, b).fit:
		if cells.get(c, "") == value:
			continue
		if not cells.has(c) and cells.size() + added.size() >= MAX_CELLS:
			who.nag("plan_full", "[too_much_marking]")
			break
		added.append(c)
	for c: Vector3i in added:
		cells[c] = value
		forms.erase(c)
	if not added.is_empty():
		changed.emit(added, value)
	elif work == "reap":
		who.nag("plan_none", "[nothing_to_gather_here]")
	return added.size()


## The farming mode's action button: does the work of one mark within reach of `who`
## (near: the lowest, the nearest), with the tool of the bag that does it best (a hoe,
## a can with water, a sickle or bare hands, the seeds of the mark), on as many marked
## cells round it as the tool works in a swing; the marks done go. Marks that can no
## longer be done go too; those that wait (green crops, no tool, winter) stay. The swing
## of the work, {"swing", "idle"} when nothing could be done (said why).
func farm(actions, who) -> Dictionary:
	var wait := ""
	var marks := near(who, true)
	var mine := {}
	for c in marks:
		mine[c] = true
	for c in marks:
		if not cells.has(c):
			continue
		var done: Variant = _farm_cell(actions, who, c, cells[c], mine)
		if done is Dictionary:
			return done
		if done is String and wait == "":
			wait = done
	if wait != "":
		who.nag("farm_wait", wait)
	elif marks.is_empty():
		who.nag("farm_none", "[no_marking_nearby_draw_it]")
	return {"swing": actions.IDLE_SWING, "idle": true}


## The work of mark `v` on cell `c` (see farm), `mine` the marks within reach: the
## work done (a Dictionary: {"swing"} when the hands are busy), why it waits (a String,
## the mark kept), or null (the mark gone or passed by).
func _farm_cell(actions, who, c: Vector3i, v: String, mine: Dictionary) -> Variant:
	var w = actions.world
	if not actions.territory_allows(who, c, "build"):
		return null
	var m: int = w.get_cell(c.x, c.y, c.z)
	var bed := Mat.is_bed(m)
	match v:
		TILL:
			if bed or not actions.can_till(c):
				_drop([c])
				return null
			return _till(actions, who, c, v, mine)
		WATER:
			if not actions.can_water(c):
				_drop([c])
				return null
			var can := _best(who, func(t: Dictionary) -> bool: return Tools.can_water(t))
			if can == "":
				return "[no_watering_can_with_water]"
			var cs := _around(c, v, Tools.of(can), mine, func(x: Vector3i) -> bool: return actions.can_water(x))
			return _done(actions, actions.water(who, cs, can), cs)
		REAP:
			if actions.crop_on(c) == "" or Plants.is_sapling(actions.crop_on(c)):
				_drop([c])
				return null
			if not actions.ripe_at(c):
				return "[not_ripe_yet_n2]"
			var crop: Dictionary = Plants.BY_ID.get(actions.crop_on(c), {})
			var tool := _best(who, func(t: Dictionary) -> bool: return t.tool != "hand" and Tools.can_reap(t, crop))
			var t := Tools.of(tool)
			var cs := _around(c, v, t, mine, func(x: Vector3i) -> bool: return actions.can_reap(x, t))
			return _done(actions, actions.reap(who, cs, tool), cs)
	# A mark to sow: the item sown.
	var seed := sown(v)
	if seed == "" or not actions.plantable(seed, c):
		_drop([c])
		return null
	return _sow(actions, who, c, v, seed, bed, mine)


## Sows or plants `seed` on cell `c` marked `v` (see _farm_cell), tilling it first when
## it takes a bed and the bag holds a hoe.
func _sow(actions, who, c: Vector3i, v: String, seed: String, bed: bool, mine: Dictionary) -> Variant:
	if who.inventory.count(seed) == 0:
		return Lang.line("[not_in_the_bag]", [Items.title(seed)])
	if Plants.is_crop(Items.get_item(seed).get("crop", "")):
		if actions.clock.season == actions.WINTER:
			return "[no_sowing_in_winter_wait]"
		# Ground not tilled is tilled first with a hoe of the bag, else sown wild (not
		# what is sown on water or bare ground: ActionsFarm.dry_crop).
		if not bed and not actions.dry_crop(Items.get_item(seed).crop) and _best(who, func(t: Dictionary) -> bool: return Tools.can_till(t)) != "":
			return _till(actions, who, c, v, mine)
	if not actions._can_plant(who, seed, c):
		return null
	if not actions.plant_at(who, seed, c):
		return {"swing": actions.IDLE_SWING}
	_drop([c])
	return actions.work(actions.FRONT_PLACE_SWING, "reach", (Vector3(c) + Vector3(0.5, 1.0, 0.5)) * CELL)


## Tills the marked cells round `c` (marks `v`, within reach: `mine`) with the best hoe
## of the bag; a mark to till goes when done, a mark to sow stays to be sown.
func _till(actions, who, c: Vector3i, v: String, mine: Dictionary) -> Variant:
	var hoe := _best(who, func(t: Dictionary) -> bool: return Tools.can_till(t))
	if hoe == "":
		return "[no_hoe_to_till_a]"
	var cs := _around(c, v, Tools.of(hoe), mine, func(x: Vector3i) -> bool: return actions.can_till(x))
	var done: Dictionary = actions.till(who, cs, hoe)
	if done.is_empty():
		return {"swing": actions.IDLE_SWING}
	if v == TILL:
		_drop(cs)
	return done


## The work `done` on cells `cs` (their marks go), {"swing"} when nothing was done (the
## hands busy).
func _done(actions, done: Dictionary, cs: Array[Vector3i]) -> Dictionary:
	if done.is_empty():
		return {"swing": actions.IDLE_SWING}
	_drop(cs)
	return done


## Cell `c` and the cells round it (Tools.area_cells) marked `v` within reach (`mine`)
## that pass `fits`, as many as tool `t` works in a swing (its `area`).
func _around(c: Vector3i, v: String, t: Dictionary, mine: Dictionary, fits: Callable) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in Tools.area_cells(c, Vector3i.UP):
		if out.size() >= maxi(1, t.get("area", 1)):
			break
		if mine.has(x) and cells.get(x, "") == v and fits.call(x):
			out.append(x)
	return out


## The tool of the bag of `who` that passes `fits` and works the most cells a swing
## (its `area`), "" for none.
static func _best(who, fits: Callable) -> String:
	var best := ""
	var area := -1
	for s in who.inventory.slots:
		if s == null or not Tools.is_tool_item(s[0]):
			continue
		var t := Tools.of(s[0])
		if fits.call(t) and int(t.get("area", 1)) > area:
			best = s[0]
			area = int(t.get("area", 1))
	return best
