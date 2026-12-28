extends "res://tests/unit/test_case.gd"
## Building decay (Decay, decision 186): built cells nobody tends crack at the pace of
## their material, the ground and what the generator left never; a player near or a
## claim keeps a chunk tended; a crack stays when someone comes back and goes when the
## cell changes; the save keeps it all; switched off, nothing decays; the session runs it;
## the clients are told the cracks of their chunks; a cracked cell breaks in half the time
## and is drawn with the crack mark, never merged; a boardwalk laid into the ground rots
## into earth, a paved road never; a crack grows in three steps before the cell falls; a built
## cell keeps the day it was set and is drawn worn by its age.
## Things of wood and iron grow old as they stand: the game day each was set down on is kept
## through saves, a move and whatever sets it down anew (Placed.put), told to the client from
## afar too, and goes to the world shader as the scale of its node (Props._worn_scale); and the
## shader knows its boards by a byte of every face (VoxelBoards), of its own wood alone.

const Decay := preload("res://src/shared/game/placed/decay.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Props := preload("res://src/client/game/props.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const Relocation := preload("res://src/shared/game/people/relocation.gd")
const VoxelBoards := preload("res://src/client/view/models/voxel_boards.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

const CHEST := "tools:chest"


func run() -> void:
	_test_paces()
	_test_session()
	_test_sent_and_dug()
	_test_ruins()
	_test_roads()
	_test_steps()
	_test_wear()
	_test_thing_day()
	_test_thing_told()
	_test_thing_scale()
	_test_thing_stuffs()
	_test_thing_faces()


## A world of 4 by 4 chunks with a stone floor and walls of each material far from the
## player, one wall near them and one in a claim.
func _world() -> WorldData:
	var w := WorldData.new(8, Vector2i(64, 64))
	for z in 64:
		for x in 64:
			w.set_cell(x, 0, z, Mat.STONE)
	return w


## Steps `d` with `days` game days spread over enough steps for every look and scan.
func _run(d: Decay, players: Array, days: float) -> void:
	var n := 1000
	for i in n:
		d.step(days / n, players, Decay.LOOK_EVERY + 0.01)


func _test_paces() -> void:
	var w := _world()
	var planks := Mat.index("materials:planks")
	var wattle := Mat.index("materials:wattle")
	var brick := Mat.index("materials:brick")
	_check(planks >= 0 and wattle >= 0 and brick >= 0, "the building materials are there")
	_check(Mat.decays[wattle] > Mat.decays[planks] and Mat.decays[planks] > Mat.decays[brick]
		and Mat.decays[Mat.DIRT] == 0.0 and Mat.decays[Mat.STONE] == 0.0,
		"wattle decays faster than wood, wood faster than brick; the ground never")
	var far_planks := Vector3i(40, 1, 40)
	var far_wattle := Vector3i(41, 1, 40)
	var far_brick := Vector3i(42, 1, 40)
	var far_dirt := Vector3i(43, 1, 40)
	var wild := Vector3i(44, 1, 40)
	var near := Vector3i(8, 1, 8)
	var claimed := Vector3i(56, 1, 8)
	w.set_cell(far_planks.x, 1, far_planks.z, planks)
	w.set_cell(far_wattle.x, 1, far_wattle.z, wattle)
	w.set_cell(far_brick.x, 1, far_brick.z, brick)
	w.set_cell(far_dirt.x, 1, far_dirt.z, Mat.DIRT)
	w.set_cell(wild.x, 1, wild.z, planks)
	w.set_natural(wild.x, 1, wild.z, true)
	w.set_cell(near.x, 1, near.z, planks)
	w.set_cell(claimed.x, 1, claimed.z, planks)
	var rules = Rules.of({"building_decay_days": 1.0, "territory_start": 100})
	var t := Territory.new()
	t.rules = rules
	t.teams = Teams.new()
	t.add_claim(1, {"cell": claimed}, "Аня")
	var d := Decay.new()
	d.world = w
	d.rules = rules
	d.territory = t
	var told: Array = []
	d.cracks_changed.connect(func(cells: Array[Vector3i], on: bool) -> void: told.append([cells.size(), on]))
	var a := _Who.new(1)
	a.position = (Vector3(near) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	_run(d, [a], 0.6)
	_check(d.is_cracked(far_wattle) and not d.is_cracked(far_planks) and not d.is_cracked(far_brick),
		"wattle cracks first (half the days of wood)")
	_run(d, [a], 0.5)
	_check(d.is_cracked(far_planks) and not d.is_cracked(far_brick), "then wood, after the days of the rules")
	_run(d, [a], 1.0)
	_check(d.is_cracked(far_brick), "brick and stone at half the pace of wood")
	_run(d, [a], 3.0)
	_check(not d.is_cracked(far_dirt) and not d.is_cracked(wild) and not d.is_cracked(Vector3i(40, 0, 40)),
		"the ground, filled in or not, and what the generator left never crack")
	_check(not d.is_cracked(near), "a wall near a player is tended and stays whole")
	_check(not d.is_cracked(claimed), "a wall in a claim stays whole")
	_check(not told.is_empty() and told.all(func(e: Array) -> bool: return e[1]), "the cracks are told")
	a.position = (Vector3(far_planks) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	_run(d, [a], 0.1)
	_check(d.passed[WorldData.chunk_key(far_planks.x, far_planks.z)] == 0.0 and d.is_cracked(far_planks),
		"a player coming back stops the clock, the cracks stay")
	w.set_cell(far_planks.x, 1, far_planks.z, Mat.AIR)
	_check(not d.is_cracked(far_planks), "a cell dug out is not cracked any more")
	w.set_cell(far_wattle.x, 1, far_wattle.z, planks)
	_check(not d.is_cracked(far_wattle), "a cell built anew over a crack is whole")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(d.to_dict()))
	var back := Decay.new()
	var w_back := _world()
	back.world = w_back
	back.rules = rules
	back.from_dict(saved)
	_check(back.time == snappedf(d.time, 0.001) and back.is_cracked(far_brick) and not back.is_cracked(far_planks)
		and back.tended.size() == d.tended.size(), "the save keeps the time, the tended chunks and the cracks through JSON")
	var off := Decay.new()
	off.from_dict({"on": false})
	_check(not off.on and not saved.has("off") and bool(saved.on), "a world keeps its switch")
	var w2 := _world()
	w2.set_cell(far_planks.x, 1, far_planks.z, planks)
	var d2 := Decay.new()
	d2.world = w2
	d2.rules = Rules.of({"building_decay_days": 1.0, "building_decay": false})
	_run(d2, [a], 5.0)
	_check(not d2.is_cracked(far_planks), "with the server's rule off nothing decays")
	d2.rules.building_decay = true
	d2.on = false
	_run(d2, [a], 5.0)
	_check(not d2.is_cracked(far_planks), "nor with the world's switch off")


## The session steps it with the things: a wall far from the one player cracks.
func _test_session() -> void:
	var w := _world()
	var planks := Mat.index("materials:planks")
	w.set_cell(40, 1, 40, planks)
	var s := Session.new(w, null, Clock.new(), Rules.of({"building_decay_days": 0.01}), Placed.new())
	var a := _Who.new(1)
	a.position = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	s.players.append(a)
	for i in 400:
		s.decay.step(0.001, s.players, Decay.LOOK_EVERY + 0.01)
	_check(s.decay.is_cracked(Vector3i(40, 1, 40)), "the session's decay cracks a wall nobody tends")
	var flat := w.cracks_of(Vector2i(2, 2))
	_check(flat == PackedInt32Array([40, 1, 40, 3]), "the world lists a chunk's cracks with their steps (long left: three)")
	var copy := _world()
	copy.take_cracks(Vector2i(2, 2), flat)
	_check(copy.is_cracked(40, 1, 40) and not copy.is_cracked(41, 1, 40), "a client's copy takes them")


## A client is told a chunk's cracks: the list over a socket, which chunk over the loop;
## a cracked cell is dug in half the time; the mesher marks its faces.
func _test_sent_and_dug() -> void:
	var w := _world()
	var planks := Mat.index("materials:planks")
	var cell := Vector3i(40, 1, 40)
	w.set_cell(cell.x, cell.y, cell.z, planks)
	w.set_cell(cell.x + 2, cell.y, cell.z, planks)
	var s := Session.new(w, null, Clock.new(), Rules.of({}), Placed.new())
	var host := LocalHost.new(s)
	var net := host.join()
	host.link.send_world = true
	for cz in 4:
		for cx in 4:
			host.link._sent[Vector2i(cx, cz)] = true
	host.flush(net)
	var got: Array = []
	net.event.connect(func(kind: String, args: Variant) -> void:
		if kind == Protocol.CRACKS:
			got.append(args))
	w.crack(cell, planks)
	var one: Array[Vector3i] = [cell]
	s.decay.cracks_changed.emit(one, true)
	host.flush(net)
	_check(got == [[Vector2i(2, 2), PackedInt32Array([40, 1, 40, 1]), PackedInt32Array()]],
		"over a socket the chunk's cracks are sent (and its build days, none known here)")
	got.clear()
	host.link.send_world = false
	s.decay.cracks_changed.emit(one, true)
	host.flush(net)
	_check(got == [[Vector2i(2, 2)]], "over the loop only which chunk")
	var hand := Tools.of("")
	_check(is_equal_approx(s.actions.cell_swing(hand, cell), s.actions.cell_swing(hand, cell + Vector3i(2, 0, 0)) * 0.5),
		"a cracked cell breaks in half the time")
	var meshes: Array = ChunkMesher.build_chunk(w, 32, 32, 16)
	var cols: PackedColorArray = (meshes[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var marked := 0
	for c in cols:
		if c.r > 0.9 and absf(c.g - ChunkMesher.CRACKED_GREEN[0]) < 0.01:
			marked += 1
	_check(marked == 5 * 4, "the cracked cell's five open faces are drawn marked, the other block's not")

## A wall nobody tends loses a row a stage from the top, its lowest row left cracked (the
## ruin); a roof over air falls; a fence falls apart, a chest stays; a cracked cell dug
## gives its item about half the time; the clients hear of what fell.
func _test_ruins() -> void:
	var w := _world()
	var planks := Mat.index("materials:planks")
	for y in range(1, 5):
		w.set_cell(40, y, 40, planks)
	w.set_cell(44, 3, 40, planks)
	var s := Session.new(w, null, Clock.new(), Rules.of({"building_decay_days": 1.0}), Placed.new())
	s.placed.world = w
	var fence: Dictionary = s.placed.put("tools:fence", Vector3i(42, 1, 44))
	var chest: Dictionary = s.placed.put("tools:chest", Vector3i(46, 1, 44))
	_check(not fence.is_empty() and not chest.is_empty(), "a fence and a chest set down")
	var fell: Array = []
	s.decay.crumbled.connect(func(cells: Array[Vector3i], mats: PackedInt32Array) -> void:
		for k in cells.size():
			fell.append([cells[k], mats[k]]))
	var a := _Who.new(1)
	a.position = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	_run(s.decay, [a], 1.1)
	_check(s.decay.is_cracked(Vector3i(40, 4, 40)) and w.get_cell(40, 4, 40) == planks, "first the wall cracks")
	_run(s.decay, [a], 1.0)
	_check(w.get_cell(40, 4, 40) == Mat.AIR and w.get_cell(40, 3, 40) == planks, "then its top row falls")
	_check(w.get_cell(44, 3, 40) == Mat.AIR, "a roof over air falls")
	_check(not s.placed.things.has(fence) and s.placed.things.has(chest), "a fence falls apart, a chest stays")
	_check(fell.has([Vector3i(40, 4, 40), planks]) and fell.has([Vector3i(42, 1, 44), -1]), "what fell is told")
	_run(s.decay, [a], 5.0)
	_check(w.get_cell(40, 3, 40) == Mat.AIR and w.get_cell(40, 2, 40) == Mat.AIR and w.get_cell(40, 1, 40) == planks
		and s.decay.is_cracked(Vector3i(40, 1, 40)), "row by row, the lowest stays, cracked: the ruin")
	# A long neglect at once (a server long without players near) takes the rows it owes.
	for y in range(1, 5):
		w.set_cell(50, y, 40, planks)
	# (Built with its builder there: the chunk is tended then.)
	var builder := _Who.new(2)
	builder.position = Vector3(50.5, 1.0, 40.5) * WorldData.CELL
	s.decay.step(0.0, [builder], Decay.LOOK_EVERY + 0.01)
	for i in 200:
		s.decay.step(4.2 if i == 0 else 0.0, [], Decay.LOOK_EVERY + 0.01)
	_check(w.get_cell(50, 1, 40) == planks and w.get_cell(50, 2, 40) == Mat.AIR and w.get_cell(50, 4, 40) == Mat.AIR,
		"a long neglect at once takes every row it owes")
	# Digging rubble: about half the cells give their plank back.
	var host := LocalHost.new(s)
	host.join()
	var who = host.player
	who.vitals.fatigue = false
	who.teleport(Vector3(20.5, 2.0, 21.5) * WorldData.CELL)
	w.drops.clear()
	var got := 0
	for k in 40:
		var c := Vector3i(k % 8 + 17, 1 + k / 8, 20)
		w.set_cell(c.x, c.y, c.z, planks)
		w.crack(c, planks)
		var one: Array[Vector3i] = [c]
		s.actions.dig(who, one, 0.1)
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if str(d[0]).ends_with("planks"):
				got += int(d[3]) if d[3] is int else int(d[3].get("n", 1))
	_check(got >= 8 and got <= 32, "a cracked cell dug gives its item about half the time (%d of 40)" % got)

class _Who:
	var id := 0
	var position := Vector3.ZERO

	func _init(i: int) -> void:
		id = i

	func is_dead() -> bool:
		return false


## Roads laid into the natural ground (decision 210): a boardwalk nobody tends cracks after
## its days (half the pace of planks) and then rots into earth that keeps the ground's
## slope; a paved road never decays.
func _test_roads() -> void:
	var w := _world()
	var deck := Mat.index("materials:boardwalk")
	var paving := Mat.index("materials:paving")
	_check(deck >= 0 and paving >= 0 and Mat.is_laid(deck) and Mat.is_laid(paving), "the roads are there, laid")
	_check(Mat.decays[deck] > 0.0 and Mat.decays[deck] < Mat.decays[Mat.index("materials:planks")]
		and Mat.decays[paving] == 0.0, "a boardwalk decays slower than planks, a paved road never")
	var board := Vector3i(40, 1, 42)
	var sett := Vector3i(42, 1, 42)
	for c: Vector3i in [board, sett]:
		w.set_cell(c.x, c.y, c.z, Mat.DIRT)
		w.set_natural(c.x, c.y, c.z, true)
	w.set_material(board.x, board.y, board.z, deck)
	w.set_material(sett.x, sett.y, sett.z, paving)
	var d := Decay.new()
	d.world = w
	d.rules = Rules.of({"building_decay_days": 1.0})
	var a := _Who.new(1)
	a.position = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	_run(d, [a], 1.5)
	_check(not d.is_cracked(board), "a boardwalk stays whole for its first days")
	_run(d, [a], 1.0)
	_check(d.is_cracked(board) and w.get_cell(board.x, board.y, board.z) == deck, "then it cracks")
	_run(d, [a], 2.2)
	_check(w.get_cell(board.x, board.y, board.z) == Mat.DIRT and w.is_natural(board.x, board.y, board.z)
		and not d.is_cracked(board), "and rots into earth, natural ground again")
	_check(w.get_cell(sett.x, sett.y, sett.z) == paving and not d.is_cracked(sett), "a paved road never decays")


## A crack takes a step each third of a stage after the first whole stage (one, two, three
## cracks); the next whole stage the cell falls, as long after as before; the save and a
## client's copy keep the steps.
func _test_steps() -> void:
	var w := _world()
	var planks := Mat.index("materials:planks")
	var top := Vector3i(40, 2, 40)
	var low := Vector3i(40, 1, 40)
	w.set_cell(low.x, low.y, low.z, planks)
	w.set_cell(top.x, top.y, top.z, planks)
	var d := Decay.new()
	d.world = w
	d.rules = Rules.of({"building_decay_days": 3.0})
	var a := _Who.new(1)
	a.position = Vector3(4.5, 1.0, 4.5) * WorldData.CELL
	_run(d, [a], 2.9)
	_check(not d.is_cracked(top) and not d.is_cracked(low), "whole for the first stage")
	_run(d, [a], 0.2)
	_check(w.crack_step(top) == 1 and w.crack_step(low) == 1, "then one crack")
	_run(d, [a], 1.0)
	_check(w.crack_step(top) == 2, "a third of a stage on, two")
	_run(d, [a], 1.0)
	_check(w.crack_step(top) == 3 and w.get_cell(top.x, top.y, top.z) == planks, "then three, still standing")
	_run(d, [a], 1.0)
	_check(w.get_cell(top.x, top.y, top.z) == Mat.AIR and w.crack_step(low) == 3,
		"at the next whole stage the top falls, the lowest row stays with three cracks")
	var back := Decay.new()
	back.world = _world()
	back.rules = d.rules
	back.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))
	_check(back.world.crack_step(low) == 3, "the save keeps a crack's step")
	back.from_dict({"cracked": [low.x, low.y, low.z]})
	_check(back.world.crack_step(low) == 1, "a crack of a save before the steps has one")
	var copy := _world()
	copy.take_cracks(Vector2i(2, 2), w.cracks_of(Vector2i(2, 2)))
	_check(copy.crack_step(low) == 3 and copy.crack_material(low) == -1, "a client's copy takes the steps")


## A built cell of a material that decays or wears keeps the game day it was set (none while
## the day is not known, nor for the ground), its wear step grows to full in WEAR_DAYS, one of
## no known day is slightly worn; the save and a client's copy keep the days; the mesher puts
## the step into the alpha of the built faces.
func _test_wear() -> void:
	var w := _world()
	var planks := Mat.index("materials:planks")
	var cell := Vector3i(40, 1, 40)
	var key := WorldData.chunk_key(cell.x, cell.z)
	w.set_cell(cell.x, cell.y, cell.z, planks)
	_check(w.built.is_empty() and w.wear_step(cell) == WorldData.OLD_WEAR, "no day known: slightly worn")
	w.build_day = 10
	w.set_cell(cell.x, cell.y, cell.z, planks)
	w.set_cell(43, 1, 40, Mat.DIRT)
	_check(w.built.get(key, {}).get(cell, -1) == 10 and not w.built[key].has(Vector3i(43, 1, 40)),
		"a block built keeps its day, the ground none")
	_check(w.wear_step(cell) == 0, "new, unworn")
	w.build_day = 10 + int(WorldData.WEAR_DAYS / 2.0)
	_check(w.wear_step(cell) == WorldData.WEAR_STEPS / 2, "half worn in half the days")
	w.build_day = 10 + int(WorldData.WEAR_DAYS) + 40
	_check(w.wear_step(cell) == WorldData.WEAR_STEPS, "fully worn, and no more")
	var copy := _world()
	copy.take_built(key, w.built_of(key))
	_check(copy.built == w.built, "a client's copy takes the days")
	var d := Decay.new()
	d.world = w
	d.rules = Rules.of({})
	var back := Decay.new()
	back.world = _world()
	back.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))
	_check(back.world.built == w.built, "the save keeps the days")
	var cols: PackedColorArray = (ChunkMesher.build_chunk(w, 32, 32, 16)[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var worn := 0
	for c in cols:
		# (Colours are kept in 8 bits.)
		if c.b < 0.05 and absf(c.a - ChunkMesher.wear_alpha(WorldData.WEAR_STEPS)) < 0.01:
			worn += 1
	_check(worn == 5 * 4, "its five open faces carry its wear step")
	w.set_cell(cell.x, cell.y, cell.z, Mat.AIR)
	_check(not w.built.has(key), "a cell dug out forgets its day")


## What the drawing of things (Props) asks the game for here.
class _Game:
	var world
	var placed


## A thing keeps the day it was set down on; one of a save from before is of no day.
func _test_thing_day() -> void:
	var w := _flat()
	var placed := _placed(w)
	_check(not placed.put(CHEST, Vector3i(4, 1, 4)).has("set_day"), "where no day is counted a thing has none")
	w.build_day = 12
	var chest := placed.put(CHEST, Vector3i(8, 1, 8), {"by": 1})
	var table := placed.put("tools:table", Vector3i(12, 1, 12))
	_check(chest.set_day == 12 and table.set_day == 12, "a thing set down keeps the day")
	w.build_day = 40
	placed._renew(table, {"turn": 1, "text": ""})
	placed._renew(chest, {"turn": 2})
	_check(placed.at(Vector3i(12, 1, 12)).set_day == 12 and placed.at(Vector3i(8, 1, 8)).set_day == 12 and placed.at(Vector3i(8, 1, 8)).turn == 2,
		"set down anew where it stands it grows no younger")
	var saved: Array = JSON.parse_string(JSON.stringify(placed.to_list()))
	for d: Dictionary in saved:
		if d.cell == [12.0, 1.0, 12.0]:
			d.erase("set_day")
	var again := _placed(_flat())
	again.world.build_day = 50
	again.from_list(saved)
	_check(again.at(Vector3i(8, 1, 8)).set_day == 12, "a save brings the day back")
	_check(not again.at(Vector3i(12, 1, 12)).has("set_day") and not Placed.record(again.at(Vector3i(12, 1, 12))).has("set_day"),
		"a thing of a save from before the days were kept is of no day")
	var bundle := Relocation.gather(w, placed, Vector3i(8, 1, 8), 3, 1)
	_check(bundle.things.size() == 1 and not bundle.things[0].has("set_day"), "a day of one world is not taken to another")


## The client's copy knows the day from afar already, so nothing is drawn anew for it when the chunk comes.
func _test_thing_told() -> void:
	var w := _flat()
	w.build_day = 7
	var chest := _placed(w).put(CHEST, Vector3i(8, 1, 8), {"by": 1})
	var copy := RemotePlaced.new()
	copy.world = _flat()
	copy.world.build_day = 30
	var again := []
	copy.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.item))
	copy.take_props([Placed.far_record(chest, true)], true)
	copy.take_props([Placed.record(chest)], false)
	_check(copy.at(Vector3i(8, 1, 8)).set_day == 7 and again.is_empty(), "the client knows the day a thing was set down on")
	copy.take_props([{"item": CHEST, "cell": [8, 1, 8]}], false)
	_check(not copy.at(Vector3i(8, 1, 8)).has("set_day") and again == [CHEST], "and that it is not known")


## The scale of a thing's node: a hair over a sixteenth, more with every step of its age.
func _test_thing_scale() -> void:
	var game := _Game.new()
	game.world = _flat()
	game.world.build_day = 100
	var props = Props.new(game)
	var steps := func(e: Dictionary) -> Vector3i:
		return Vector3i(((props._worn_scale(e) * 16.0 - Vector3.ONE) / Props.WEAR_SCALE).round())
	var cell := Vector3i(3, 13, 3)
	_check(steps.call({"cell": cell, "set_day": 100}) == Vector3i(0, 1, 5), "a new thing: the first step, and its level's last bits")
	_check(steps.call({"cell": cell, "set_day": 100 - int(WorldData.WEAR_DAYS)}).y == 1 + WorldData.WEAR_STEPS, "worn all it can be")
	_check(steps.call({"cell": cell, "set_day": 0}).y == 1 + WorldData.WEAR_STEPS, "no older than that")
	_check(steps.call({"cell": cell}).y == 1 + WorldData.OLD_WEAR, "of no day: a little worn")
	# As the shader reads it off the node's matrix, in floats of 32 bits.
	var node := Node3D.new()
	var told := true
	for step in WorldData.WEAR_STEPS + 1:
		for level in 8:
			node.scale = props._worn_scale({"cell": Vector3i(0, level, 0), "set_day": 100 - ceili(step * WorldData.WEAR_DAYS / WorldData.WEAR_STEPS)})
			var up := (node.transform.basis.y.length() * 16.0 - 1.0) / Props.WEAR_SCALE
			var along := (node.transform.basis.z.length() * 16.0 - 1.0) / Props.WEAR_SCALE
			told = told and absf(up - (1 + step)) < 0.1 and absf(along - level) < 0.1
	_check(told, "every step and level is told apart")
	# A ball is drawn turned and pressed (BallView): no day passed may set its scale.
	node.transform.basis = Basis(Vector3.RIGHT, 0.7).scaled(Vector3(1.0, 0.8, 0.9) / 16.0)
	var form := node.transform.basis
	props._show_age({"item": "tools:rubber_ball", "cell": cell, "set_day": 0}, node)
	_check(node.transform.basis == form, "a ball grown old keeps the form it is drawn in")
	props._show_age({"item": CHEST, "cell": cell, "set_day": 0}, node)
	_check(node.scale.is_equal_approx(props._worn_scale({"cell": cell, "set_day": 0})), "a chest shows its age")
	node.free()


## What of a thing's model is wood and iron: its own browns and greys, by what its item says it is made of.
func _test_thing_stuffs() -> void:
	var stuff := VoxelBoards.colours(VoxelProps.prop("chest"), Items.get_item(CHEST).weathers)
	_check(VoxelBoards.WOOD in stuff.values() and VoxelBoards.IRON in stuff.values(), "a chest is of boards and iron")
	for id: String in ["tools:hide_tent", "tools:kiln", "tools:stone_table", "tools:bell", "tools:feather_bed", "tools:rubber_ball"]:
		_check(Items.get_item(id).weathers == [], "%s: its browns and greys are neither wood nor iron" % id)
	for id: String in ["tools:canopy_bed", "tools:rocking_chair", "tools:tall_clock"]:
		_check(VoxelBoards.WOOD in VoxelBoards.colours(VoxelProps.prop(Items.get_item(id).prop), Items.get_item(id).weathers).values(),
			"%s: mahogany is wood" % id)
	var props = Props.new(_Game.new())
	_check(props._model("hide_tent").boards.is_empty() and not props._model("chest").boards.is_empty()
		and VoxelProps.prop("chest").boards.is_empty(), "the model a thing is drawn with has them, the one it is taken from none")
	# Bread on the table is as brown as its boards.
	var laid = props._model("table", 0, false, -1, 0, "", ["cooking:bread" if Items.has("cooking:bread") else "tools:table_jug"])
	var own := {}
	for p: Vector3i in VoxelProps.prop("table").voxels:
		own[VoxelProps.prop("table").voxels[p]] = true
	var strange := 0
	for p: Vector3i in laid.voxels:
		var c: Color = laid.voxels[p]
		strange += 1 if not own.has(c) and laid.boards.has(Color(c.r, c.g, c.b)) else 0
	_check(laid.voxels.size() > VoxelProps.prop("table").voxels.size() and strange == 0, "what lies on a table is not of its wood")


## The faces of wood and iron carry their board in the alpha, merged or not (the heat's mesh), the others a half, and a board
## is told by one byte along its whole length.
func _test_thing_faces() -> void:
	var props = Props.new(_Game.new())
	for kind: String in ["chest", "table", "fence", "cupboard"]:
		var model = props._model(kind)
		var merged := _bytes(model.build_merged_mesh(false, VoxelContour.NONE))
		var whole := _bytes(model.build_mesh(null, VoxelContour.EACH))
		var codes := {}
		var ok := true
		for at in whole:
			codes[whole[at]] = true
			ok = ok and merged.get(at) == whole[at]
		_check(ok and merged.size() == whole.size(), "%s: a face has the same board merged and not" % kind)
		var ranges := codes.keys().all(func(b: int) -> bool: return b == VoxelBoards.IRON or b == 127 or b == 128 or b > 64)
		_check(codes.size() > 4 and ranges, "%s: its boards are told apart: %d" % [kind, codes.size()])
		var ghost := _bytes(model.build_mesh(null, VoxelContour.NONE))
		_check(ghost.values().all(func(b: int) -> bool: return b == 127 or b == 128), "%s: a ghost of it is drawn plain" % kind)
	# A plank eight long and three across, by itself: one board, along its grain.
	var stuff := {Color(0.5, 0.3, 0.15): VoxelBoards.WOOD}
	var cells := {}
	for u in 8:
		for v in 3:
			cells[Vector2i(u, v + 5)] = Color(0.5, 0.3, 0.15, 64.0)
	var plank := VoxelBoards.of(cells, stuff)
	_check(plank.size() == 24 and plank.values().all(func(b: int) -> bool: return b == VoxelBoards.ALONG_U * 64 + 1 + 5),
		"a plank is one board, along its grain from its first row")


## The byte in the alpha of each voxel's face of `mesh` (a merged quad's faces one by one, its contour left out): [its
## corner, its way] -> byte.
static func _bytes(mesh: ArrayMesh) -> Dictionary:
	var a := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var words: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var out := {}
	for q in pts.size() / 4:
		if int(words[q * 4].x) >> 14 & ChunkMesher.CONTOUR != 0:
			continue
		var box := AABB(pts[q * 4], Vector3.ZERO)
		for k in range(1, 4):
			box = box.expand(pts[q * 4 + k])
		var n := Vector3i(ways[q * 4].round())
		var size := Vector3i(box.size.round())
		for x in maxi(size.x, 1):
			for y in maxi(size.y, 1):
				for z in maxi(size.z, 1):
					out[[Vector3i(box.position.round()) + Vector3i(x, y, z), n]] = roundi(colours[q * 4].a * 255.0 - 0.01)
	return out
