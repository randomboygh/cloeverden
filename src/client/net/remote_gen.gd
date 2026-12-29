extends "res://src/shared/world/world_gen.gd"
## The client's copy of the world over a socket (plan/architecture/server.md, decision
## 153, 1А; С3.2): a generator that makes nothing, but lays the land out the same as
## the server's (the seed and settings of the welcome: the biomes, the map, where the
## animals may live) and takes the chunks the server sends ready (Protocol.CHUNK, the
## record WorldGen.pack gives) as the generator takes a saved chunk: `_kept` is this,
## and a chunk's job restores the record, so the chunk is SHAPED at once. Nothing is
## generated: a chunk the server has not sent is not there, and the streamer waits for
## it. It stands in for the session where the client orders the world (Main.world_maker:
## make_chunk, make_chunks, forget_far, take_work); the server says what to forget
## (FORGET). A chunk sent again (its looks changed) is restored anew and `changed` tells
## the streamer to build its mesh again.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Session := preload("res://src/shared/game/session.gd")
## The most bytes a chunk's record may unpack to (a chunk is a few hundred KB at most).
const CHUNK_MOST := 8 << 20

## The chunk's cells and records are in again (sent again by the server).
signal changed(key: Vector2i)

## The records of the chunks sent, by key, until restored.
var packs := {}
## What the server changed (CELLS, DROPS) in a chunk sent but not restored yet, by key:
## {"cells": [[cell, value], …], "drops": the list on the ground or null}. The restore
## would lay the record over it, so it waits and goes in after (see `step`).
var held := {}
## Where the player is, in chunks: the chunks nearest it are restored first.
var home := Vector2i.ZERO
## The restore going on (make_chunks).
var _job: Job
## Microseconds spent restoring since the last call of take_work, by kind, and in all,
## as the session counts them.
var work_us := {}
var gen_us := 0


func _init(seed_value: int, sy := 48, options := {}) -> void:
	# The server puts the player (its welcome): no spawn to look for.
	super(seed_value, sy, options, false)
	seeking = false


## The chunks the server sent are what it asks of a save (`saved` stays empty: a
## generator holding itself is never freed).
func _kept():
	return self


# --- What the generator asks of a save (WorldGen.saved) -----------------------------

func has_chunk(key: Vector2i) -> bool:
	return packs.has(key)


func read_chunk(key: Vector2i) -> Dictionary:
	return packs.get(key, {})


# --- The server's chunks ------------------------------------------------------------

## Takes a chunk's record (CHUNK: `size` bytes before zstd, at most CHUNK_MOST: a server
## does not make the game take all the memory it names, 2026-11-27 audit NET-16); a
## chunk held already is put in again at once.
func take_chunk(key: Vector2i, size: int, bytes: PackedByteArray) -> bool:
	if size <= 0 or size > CHUNK_MOST:
		Journal.warn("net", "chunk %s from the server says it is %d bytes: not taken" % [key, size])
		return false
	var v: Variant = bytes_to_var(bytes.decompress(size, FileAccess.COMPRESSION_ZSTD))
	if not v is Dictionary or not world.can_unpack(v) or not _fits(key, v):
		push_error("chunk %s from the server does not fit this world" % key)
		return false
	packs[key] = v
	# The new record holds what came before it.
	held.erase(key)
	if stages.get(key, 0) > 0:
		_drop(key)
		make_chunk(key)
		changed.emit(key)
	return true


## Whether record `d` of chunk `key` (WorldData.can_unpack found its lists whole) can be laid out here: of that chunk,
## with no material this game lacks, no level over the world's top, its trees and bushes known and in it. The mesher and
## the restore would break off on such a one, and a server is someone else's.
func _fits(key: Vector2i, d: Dictionary) -> bool:
	# (In the server's own numbers when they are not the game's: `material_map`.)
	if d.key != key or Array(d.cells).max() >= (Mat.COUNT if material_map.is_empty() else material_map.size()):
		return false
	for name: String in ["air", "water", "leaf", "logs", "wild", "sloped", "corner"]:
		var levels := Array(d[name])
		if levels.min() < 0 or levels.max() > world.all_bits:
			return false
	for name: String in ["planted", "trees", "drops"]:
		if not d.get(name, []) is Array:
			return false
	for name: String in ["tree_records", "bushes", "turf"]:
		if not d.get(name, {}) is Dictionary:
			return false
	for t: Variant in d.get("planted", []):
		if not t is Array or t.size() < 4 or not (t[0] is int and t[1] is int and t[2] is int and t[3] is int) \
				or t[2] < 0 or t[2] >= Trees.SPECIES.size():
			return false
	if not _placed(key, d.get("trees", []), false, Trees.SPECIES.size()):
		return false
	for name: String in WorldData.TREE_MAPS:
		if not _placed(key, d.get("tree_records", {}).get(name, []), false):
			return false
	for name: String in WorldData.BUSH_MAPS:
		if not _placed(key, d.get("bushes", {}).get(name, []), true, Bushes.TYPES.size() if name == "bushes" else 0):
			return false
	return d.get("drops", []).all(func(e: Variant) -> bool: return e is Array)


## Whether `list` is one of [the place, what is there], each place in chunk `key`: a cell (`cells`) or a column, and with
## `kinds` what is there the number of one of so many.
static func _placed(key: Vector2i, list: Variant, cells: bool, kinds := 0) -> bool:
	if not list is Array:
		return false
	for e: Variant in list:
		if not e is Array or e.size() != 2 or not (e[0] is Vector3i if cells else e[0] is Vector2i):
			return false
		var at := Vector2i(e[0].x, e[0].z if cells else e[0].y)
		if WorldData.chunk_key(at.x, at.y) != key or kinds > 0 and not (e[1] is int and e[1] >= 0 and e[1] < kinds):
			return false
	return true


## Drops a chunk (FORGET), held or not; nothing the player changed is kept here.
func forget(key: Vector2i) -> bool:
	packs.erase(key)
	_drop(key)
	return true


func _drop(key: Vector2i) -> void:
	held.erase(key)
	if _job != null and _job.key == key:
		_job = null
	world.remove_chunk(key)
	stages.erase(key)
	layouts.erase(key)
	planted.erase(key)


## Only a chunk sent by the server has a job: its restore.
func start(key: Vector2i, stage: int, _away := false) -> Job:
	if stage != TERRAIN or not packs.has(key):
		return null
	return super(key, stage)


## A chunk can be meshed once it and the chunks around it are in (the mesher reads
## their cells at the edges; the records hold the cells final).
func needed(key: Vector2i, toward: Variant = null) -> Array:
	var m: Variant = missing(key, 1, SHAPED, toward)
	if m != null:
		return [m, SHAPED]
	return []


## Keeps cell `cell` the server set to `v` (CELLS) when its chunk is still to be restored;
## false when the chunk is in (or never came) and the cell is the caller's to take.
func hold_cell(cell: Vector3i, v: int) -> bool:
	var key := WorldData.chunk_key(cell.x, cell.z)
	if not _waiting(key):
		return false
	_held(key).cells.append([cell, v])
	return true


## Keeps the things on the ground of chunk `key` (DROPS) when it is still to be restored.
func hold_drops(key: Vector2i, list: Array) -> bool:
	if not _waiting(key):
		return false
	_held(key).drops = list
	return true


## Whether chunk `key` was sent and is not restored yet (its restore may have begun).
func _waiting(key: Vector2i) -> bool:
	return packs.has(key) and stages.get(key, 0) < SHAPED


func _held(key: Vector2i) -> Dictionary:
	if not held.has(key):
		held[key] = {"cells": [], "drops": null}
	return held[key]


## A restore done puts in what the server changed while it waited.
func step(job: Job, n: int) -> bool:
	var done := super(job, n)
	if done and held.has(job.key):
		var h: Dictionary = held[job.key]
		held.erase(job.key)
		for c: Array in h.cells:
			take_cell(world, c[0], c[1])
		if h.drops != null:
			world.drops[job.key] = h.drops
	return done


## Cell `cell` of the copy of the world `w` as the server sent it (`v`: material, form
## << 8 | the kind of water << Protocol.KIND_SHIFT). A bed watered or dried keeps its crop, and so does grass or bare ground under a
## wild sowing or a sapling: set_cell would forget it, and the crop would vanish here
## until its chunk came again.
static func take_cell(w, cell: Vector3i, v: int) -> void:
	var bed: Variant = w.field_at(cell)
	w.set_cell(cell.x, cell.y, cell.z, v & 255)
	var m := v & 255
	if bed != null and (Mat.is_bed(m) or m == Mat.GRASS or m == Mat.DIRT):
		w.set_field(cell, bed)
	w.set_form(cell.x, cell.y, cell.z, v >> 8 & 31)
	w.set_water_kind(cell.x, cell.y, cell.z, v >> Protocol.KIND_SHIFT)


# --- What the session does over the loop (Main.world_maker) -------------------------

## Restores chunk `key` and those around it that are in, at once (the loading screen).
func make_chunk(key: Vector2i) -> void:
	var t0 := Time.get_ticks_usec()
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := Vector2i(key.x + dx, key.y + dz)
			if packs.has(k) and stages.get(k, 0) == 0:
				_finish(k)
	gen_us += Time.get_ticks_usec() - t0


func _finish(key: Vector2i) -> void:
	var job := start(key, TERRAIN)
	while job != null and not step(job, 1 << 30):
		pass
	packs.erase(key)


## Restores the chunks in, nearest `home` first, a step at a time within `near_us`
## microseconds (`far_us` beyond Session.NEAR), none with `near_us` below zero (as Session.make_chunks); the time spent.
func make_chunks(near_us: int, far_us: int, _reach := 0) -> int:
	if near_us < 0:
		return 0
	var t0 := Time.get_ticks_usec()
	var worked := false
	while true:
		if _job == null:
			var key: Variant = _nearest()
			if key == null:
				break
			_job = start(key, TERRAIN)
			if _job == null:
				packs.erase(key)
				continue
		var budget := near_us if maxi(absi(_job.key.x - home.x), absi(_job.key.y - home.y)) <= Session.NEAR else far_us
		var done := false
		while not done and (Time.get_ticks_usec() - t0 < budget or not worked):
			done = step(_job, 1)
			worked = true
		if done:
			packs.erase(_job.key)
			_job = null
		if Time.get_ticks_usec() - t0 >= budget:
			break
	var spent := Time.get_ticks_usec() - t0
	gen_us += spent
	work_us["restore"] = work_us.get("restore", 0) + spent
	return spent


func _nearest() -> Variant:
	var best: Variant = null
	var best_d := 1 << 30
	for key: Vector2i in packs:
		if stages.get(key, 0) > 0:
			continue
		var d := maxi(absi(key.x - home.x), absi(key.y - home.y))
		if d < best_d:
			best_d = d
			best = key
	return best


## The server forgets for the client.
func forget_far(_n := 0) -> void:
	pass


func take_work() -> Dictionary:
	var spent := work_us
	work_us = {}
	return spent
