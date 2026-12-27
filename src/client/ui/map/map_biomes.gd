extends RefCounted
## Looks through the maps of the worlds saved before the game kept the biomes the player was in (KnownBiomes.old), so
## that what was explored in them is not lost: a map says which chunks the player saw, the world's generator which biome
## each lies in. «New world» (WorldSetup) calls `step` every frame while it is open: a little of it is done, what is
## found is known at once, and a world looked through is not looked at again.

const Biomes := preload("res://src/shared/content/biomes.gd")
const Content := preload("res://src/shared/content/content.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")

## The time it may take a frame, in microseconds, and the chunks in a row laid out at once.
const BUDGET_US := 3000
const ROW := 8

## The worlds still to look through (WorldStore.list_worlds); the first is begun once it has a generator.
var _worlds: Array = []
var _store: WorldStore = null
var _gen: WorldGen = null
## The biomes of its bundles (Biomes.tables).
var _biomes: Array = []
## The regions of its map still to look through (WorldStore.map_files), and the chunks of the one begun: rows of up to
## ROW of them.
var _regions := {}
var _rows: Array[Array] = []


func _init() -> void:
	var old := KnownBiomes.old()
	if old.is_empty():
		return
	if all_known():
		KnownBiomes.looked(old)
		return
	# The test worlds (their seeds under 0) are no places to explore; a folder without a world has no land.
	_worlds = WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.seed >= 0 and w.dir.get_file() in old)
	var here := _worlds.map(func(w: Dictionary) -> String: return w.dir.get_file())
	KnownBiomes.looked(old.filter(func(name: String) -> bool: return not name in here))


## Whether every biome a world may start in is known: the maps have nothing to tell.
static func all_known() -> bool:
	return Content.records_of("biomes", Mods.all()).all(func(r: Dictionary) -> bool:
		return r.start == "" or r.spawn or KnownBiomes.has(r.id))


func done() -> bool:
	return _worlds.is_empty()


## Looks on for BUDGET_US; whether a biome not known before was found.
func step() -> bool:
	if done():
		return false
	var t0 := Time.get_ticks_usec()
	var found := {}
	# The land of that world: the biomes of its bundles in place of those the game plays with (LandMap does the same).
	TableLock.pause()
	var own := Biomes.tables()
	if _gen == null:
		_begin(_worlds[0])
	Biomes.use(_biomes)
	while not (_rows.is_empty() and _regions.is_empty()) and Time.get_ticks_usec() - t0 < BUDGET_US:
		if _rows.is_empty():
			_read(_regions.keys()[-1])
		else:
			_look(_rows.pop_back(), found)
	Biomes.use(own)
	TableLock.resume()
	var new := KnownBiomes.add(found.keys())
	if new and all_known():
		KnownBiomes.looked(KnownBiomes.old())
		_worlds.clear()
	elif _rows.is_empty() and _regions.is_empty():
		KnownBiomes.looked([_worlds.pop_front().dir.get_file()])
		_gen = null
	return new


func _begin(w: Dictionary) -> void:
	_store = WorldStore.new(w.dir)
	_regions = _store.map_files()
	# A world from before its mods were kept had every one there was (WorldStore.list_worlds).
	Biomes.refresh(Mods.expand(w.mods) if not w.mods.is_empty() else Mods.all())
	_biomes = Biomes.tables()
	_gen = WorldGen.new(w.seed, 48, w.settings, false)


## The chunks of region `key` the player saw themselves (Minimap.PALE: those a teammate passed), as rows.
func _read(key: Vector2i) -> void:
	var pixels: Variant = _store.read_var(_regions[key])
	_regions.erase(key)
	if not pixels is PackedByteArray or pixels.size() != Minimap.REGION_PX * Minimap.REGION_PX * 4:
		return
	for z in Minimap.REGION:
		for x0 in range(0, Minimap.REGION, ROW):
			var seen := range(x0, x0 + ROW).filter(func(x: int) -> bool:
				return pixels[(z * Minimap.CHUNK_PX * Minimap.REGION_PX + x * Minimap.CHUNK_PX) * 4 + 3] == 255)
			if not seen.is_empty():
				_rows.append([key * Minimap.REGION + Vector2i(0, z), seen])


## Adds the biomes in the middles of the chunks of row `row` to `found`: [the chunk its columns count from, their x].
func _look(row: Array, found: Dictionary) -> void:
	var first: int = row[1][0]
	var at: Vector2i = (row[0] + Vector2i(first, 0)) * WorldData.CHUNK + Vector2i.ONE * WorldData.CHUNK / 2
	var land := _gen.lay_out_apart(at.x, at.y, row[1][-1] - first + 1, 1, WorldData.CHUNK)
	for x: int in row[1]:
		found[Biomes.of(land.biome[x - first]).get("id", "")] = true
