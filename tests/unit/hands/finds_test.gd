extends "res://tests/unit/test_case.gd"
## What is found now and then (Finds, decision 240): as much of it as the chances say, from the first try on, and no
## wait longer than two averages; the same through digging, mowing, felling and the pan; what is left until the next
## find is kept in the player's record.

const ServerStore := preload("res://src/server/server_store.gd")
const FLINT := "resources:flint"


func run() -> void:
	_test_average_and_wait()
	_test_from_the_first_try()
	_test_changing_chance()
	_test_sure_and_never()
	_test_kept()
	_test_record()
	_test_dig()
	_test_mow()
	_test_fell()
	_test_pan()


## `n` tries for item `id` with chance `p`: {"count" (the finds), "longest" (the most tries to a find), "waits" (how many
## different waits there were)}.
func _tries(finds: Finds, id: String, p: float, n: int) -> Dictionary:
	var out := {"count": 0, "longest": 0}
	var waits := {}
	var since := 0
	for i in n:
		since += 1
		if finds.found(id, p):
			out.count += 1
			out.longest = maxi(out.longest, since)
			waits[since] = true
			since = 0
	out.waits = waits.size()
	return out


func _test_average_and_wait() -> void:
	for p: float in [0.01, 0.03, 0.15, 0.4, 0.8]:
		var n := int(600.0 / p)
		var got := _tries(Finds.new(), FLINT, p, n)
		var most := ceili(Finds.MOST / p)
		_check(absf(got.count / 600.0 - 1.0) < 0.08, "at a chance of %.2f as much is found as before: %d of 600" % [p, got.count])
		_check(got.longest <= most and got.waits > mini(most, 40) / 2,
			"and never later than two averages, when still not known: at most %d tries of %d, %d different waits" % [got.longest, most, got.waits])
	# The longest wait there is: a whole MOST left.
	for p: float in [0.01, 0.02, 0.03, 0.08, 0.15]:
		var finds := Finds.new()
		finds.left[FLINT] = Finds.MOST
		var tries := 1
		while not finds.found(FLINT, p) and tries < 1000:
			tries += 1
		_check(tries == ceili(Finds.MOST / p), "the longest wait at %.2f is %d tries" % [p, tries])


## A character who has just begun, or whose save knows of no finds yet, finds as much on the average as the chances say:
## neither the first find is late for all of them nor a share of it lost for good.
func _test_from_the_first_try() -> void:
	const MANY := 4000
	const P := 0.05
	var after := {5: 0, 20: 0, 60: 0}
	for k in MANY:
		var finds := Finds.new()
		var count := 0
		for i in 60:
			count += int(finds.found(FLINT, P))
			if after.has(i + 1):
				after[i + 1] += count
	for n: int in after:
		var mean: float = after[n] / float(MANY)
		_check(absf(mean / (n * P) - 1.0) < 0.08, "after the first %d tries at %.2f a character has found %.3f, by the chance %.3f" % [n, P, mean, n * P])


## A chance that changes from try to try (a skill grown, the height of the river, sand and dirt in turn) counts as much
## as each try is worth.
func _test_changing_chance() -> void:
	var finds := Finds.new()
	var chances := [0.02, 0.15, 0.4, 0.06]
	var worth := 0.0
	var count := 0
	var since := 0.0
	var longest := 0.0
	for i in 4000:
		var p: float = chances[i % chances.size()]
		worth += p
		since += p
		if finds.found(FLINT, p):
			count += 1
			longest = maxf(longest, since)
			since = 0.0
	_check(absf(count / worth - 1.0) < 0.08 and longest <= Finds.MOST + 0.4,
		"with chances that change the finds come to their sum: %d of %.0f, the longest wait %.2f averages" % [count, worth, longest])


func _test_sure_and_never() -> void:
	var finds := Finds.new()
	_check(not finds.found(FLINT, 0.0) and not finds.found(FLINT, -1.0) and not finds.found("", 0.0)
		and finds.found(FLINT, 1.0) and finds.found(FLINT, 1.4) and finds.left.is_empty(),
		"a chance of nothing never finds, one of one always does, and neither moves the wait")
	finds.left = {FLINT: 0.5, "materials:chalk": 0.5}
	_check(not finds.found(FLINT, 0.2) and is_equal_approx(finds.left[FLINT], 0.3) and finds.left["materials:chalk"] == 0.5,
		"a try takes its chance off the wait for that thing alone: %s" % [finds.left])
	finds.lost(FLINT)
	_check(finds.found(FLINT, 0.01), "a find lost for want of room comes with the next try")


func _test_kept() -> void:
	var finds := Finds.new()
	for id: String in [FLINT, "materials:chalk", "plants:carrot_seeds"]:
		finds.found(id, 0.04)
	var saved := finds.to_dict()
	var back := Finds.new()
	back.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(saved.size() == 3 and back.to_dict() == saved, "what is left goes through a save as it was: %s" % [saved])
	var same := true
	for i in 100:
		var due: bool = finds.left[FLINT] <= 0.04
		same = same and finds.found(FLINT, 0.04) == due and back.found(FLINT, 0.04) == due
		if due:
			break
	_check(same, "and the next find comes with the same try")
	back.from_dict({"core:cord": 0.25, "gone:mod": 0.5, FLINT: 7.0, "materials:chalk": "1", "materials:ochre": null})
	_check(back.left == {"materials:cord": 0.25, FLINT: Finds.MOST},
		"a thing renamed keeps its wait, one no longer loaded and junk are left out, none is over two averages: %s" % [back.left])


## The server's record of a player: what is left until the finds is in it and comes back, one from before has none, and
## the state told the client (Character.to_dict) says nothing of it.
func _test_record() -> void:
	var a := _link()
	a.link.who.finds.left = {FLINT: 0.75}
	var record: Dictionary = JSON.parse_string(JSON.stringify(ServerStore.record_of(a)))
	var b := _link()
	ServerStore.restore(b.link, record)
	_check(b.link.who.finds.left == {FLINT: 0.75}, "a player's record keeps what is left until the next finds: %s" % [b.link.who.finds.left])
	record.erase("finds")
	var c := _link()
	ServerStore.restore(c.link, record)
	var before: bool = c.link.who.finds.left.is_empty()
	c.link.who.finds.found(FLINT, 0.01)
	_check(before and c.link.who.finds.left.has(FLINT), "a record from before has none: the first try draws it")
	_check(not JSON.stringify(a.link.who.to_dict()).contains(FLINT), "the client is not told what is left")


## An account as ServerStore.record_of asks it: a player in a world of their own.
func _link() -> Account:
	var a := Account.new()
	a.link = Link.new()
	a.link.workshop = Workshop.new(a.link.who, Placed.new(), Rules.new())
	return a


class Account extends RefCounted:
	var id := 1
	var name := "Ann"
	var link


class Link extends RefCounted:
	var who := Player.new()
	var workshop


class Player extends Survivor:
	func teleport(to: Vector3) -> void:
		at = to


## Stone with dirt over it, 48 cells square.
func _ground() -> WorldData:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	return w


## How many of `id` lie on the ground of `w`, taken away as they are counted.
func _take(w: WorldData, id: String) -> int:
	var n := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			n += WorldActions.count(d) if d[0] == id else 0
	w.drops.clear()
	return n


## Flint in the dirt: as much as its chance says, no later than the 14th cell. A find that cannot come where one digs
## (chalk in a meadow, a fossil just under the grass) is not waited for there.
func _test_dig() -> void:
	var w := _ground()
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(20.5, 2.0, 21.5) * WorldData.CELL
	var cell := Vector3i(20, 1, 20)
	var p: float = Mat.RECORDS[Mat.DIRT].bonus_chance
	_check(Mat.RECORDS[Mat.DIRT].bonus == FLINT and p > 0.0, "dirt hides flint")
	var count := 0
	var since := 0
	var longest := 0
	for i in 1500:
		w.set_cell(cell.x, cell.y, cell.z, Mat.DIRT)
		actions.dig(who, [cell] as Array[Vector3i], 0.0)
		since += 1
		if _take(w, FLINT) > 0:
			count += 1
			longest = maxi(longest, since)
			since = 0
	_check(absf(count / (1500.0 * p) - 1.0) < 0.15 and longest <= ceili(Finds.MOST / p),
		"flint comes out of the dirt as often as before, no later than the 14th cell: %d of %.0f, at most %d" % [count, 1500.0 * p, longest])
	var rock := Vector3i(5, 0, 5)
	var dig_rock := func(biome: String) -> void:
		w.chunk_at(5, 5).biome[WorldData.col_of(5, 5)] = Biomes.index(biome)
		w.set_cell(rock.x, rock.y, rock.z, Mat.STONE)
		w.set_natural(rock.x, rock.y, rock.z, true)
		actions.dig(who, [rock] as Array[Vector3i], 0.0)
	w.sea_level = 0
	dig_rock.call("biomes:meadow")
	_check(who.finds.left.has("materials:lodestone") and not who.finds.left.has("materials:chalk")
		and not who.finds.left.has("materials:ammonite"), "stone dug in a meadow, not deep: neither chalk nor a fossil is nearer")
	dig_rock.call("biomes:plateau")
	_check(who.finds.left.has("materials:chalk"), "on the plateau chalk is")


## Seeds of wild plants: the same flower cut again and again on one day gives them no later than two averages (rolled
## by the cell and the day, it gave them at every cut or at none), those of another land never.
func _test_mow() -> void:
	var w := _ground()
	for z in 48:
		for x in 48:
			w.set_cell(x, 1, z, Mat.GRASS)
	for key: Vector2i in w.chunks:
		w.chunks[key].biome.fill(Biomes.index("biomes:meadow"))
	var actions := WorldActions.new(w, Clock.new(), Rules.new())
	var who := Who.new()
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	var cell := Vector3i(-1, -1, -1)
	for i in 48 * 48:
		var c := Vector3i(i % 48, 1, i / 48)
		if actions.in_season(Grass.plants_on(w, c.x, c.y, c.z), c) == [Plants.FLOWERS]:
			cell = c
			break
	_check(cell.y == 1, "a flower grows in the meadow")
	if cell.y != 1:
		return
	var id := "plants:flowers_seeds"
	var p: float = Plants.BY_ID[Plants.FLOWERS].finds[id]
	var tries := int(60.0 / p)
	var count := 0
	var since := 0
	var longest := 0
	for i in tries:
		w.set_turf(cell, null)
		actions.mow(who, [cell] as Array[Vector3i])
		since += 1
		if _take(w, id) > 0:
			count += 1
			longest = maxi(longest, since)
			since = 0
	_check(count > 45 and count < 75 and longest <= ceili(Finds.MOST / p),
		"one flower cut again and again on one day gives its seeds %d times of 60, with the %dth cut of %d at the latest"
		% [count, longest, ceili(Finds.MOST / p)])
	_check(not who.finds.left.has("plants:flowers_seeds_white") and Plants.BY_ID[Plants.FLOWERS].finds.has("plants:flowers_seeds_white"),
		"the seeds of another land's flowers are not waited for in a meadow: %s" % [who.finds.left.keys()])


## Acorns under the oaks one fells: with 0.4 a tree under one of any five in a row, as many as before.
func _test_fell() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var actions := WorldActions.new(w, Clock.new(), Rules.new())
	var who := Who.new()
	who.position = Vector3(24.5, 1.0, 26.5) * WorldData.CELL
	var oak := Trees.index("plants:oak")
	var s: Dictionary = Trees.SPECIES[oak]
	var felled := 0
	var count := 0
	var since := 0
	var longest := 0
	for i in 60:
		Growth.place(w, 24, 1, 24, oak)
		felled += int(actions.fell(who, Vector3i(24, 2, 24)))
		# Its stump out, for the next one.
		actions.fell(who, Vector3i(24, 1, 24))
		since += 1
		if _take(w, s.seed) > 0:
			count += 1
			longest = maxi(longest, since)
			since = 0
	_check(felled == 60 and count >= 18 and count <= 30 and longest <= ceili(Finds.MOST / s.seed_chance),
		"acorns lie under %d oaks of %d by a chance of %.1f, under the %dth in a row at the latest" % [count, felled, s.seed_chance, longest])


## A pan's find the bag has no room for is not lost: it comes with the first wash once there is room.
func _test_pan() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if z <= 11 else Mat.DIRT)
	var rules := Rules.new()
	rules.tool_wear = false
	var actions := WorldActions.new(w, Clock.new(), rules)
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.give("tools:gold_pan", 1)
	who.hands = ["tools:gold_pan", ""]
	while who.inventory.add("tools:stone_axe", 1) > 0:
		pass
	for id: String in Items.get_item("tools:gold_pan").pan.finds:
		who.finds.left[id] = 0.0 if id == FLINT else Finds.MOST
	actions.act_in_front(who, 40)
	_check(who.inventory.count(FLINT) == 0 and who.finds.left[FLINT] == 0.0, "a full bag takes no flint out of the pan")
	who.inventory.remove("tools:stone_axe", 1)
	actions.act_in_front(who, 40)
	_check(who.inventory.count(FLINT) == 1 and who.finds.left[FLINT] > 0.0, "with room in it the next wash gives it")
