extends RefCounted
## Which world the game starts with, and what its save says of it: the one played last, else the one the settings ask
## for. The first part of save_game.gd, which saves it; the main menu's scene, which only names it on «Продолжить», loads
## no more than this (src/client/start.gd). `game` is the Main node or that scene.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Mods := preload("res://src/shared/content/mods.gd")
## Compiled only when the benchmark's world starts: the main menu's scene has this script too.
const BENCH_SETTINGS := "res://src/client/ui/bench/bench_settings.gd"
## Compiled only when a world's file was taking the place of a world as the game stopped.
const WORLD_FILE := "res://src/client/ui/menu/world_file.gd"

var game
var enabled := true
## The next world chosen is the benchmark's (Benchmark.start): made anew and never saved,
## the world to start next time (current.json) left as it was; once.
static var bench_next := false
var store: WorldStore
## The world has a save (read at the start or written since): its world.json.
var has_save := false
var meta := {}
## The mods and bundles the save was made with that are not here (Mods.missing): the
## world is not opened (main.begin_world, the menu says why) and nothing is written to
## its save.
var missing: Array = []
## Why the save of the world cannot be opened (neither world.json nor world.json.bak can
## be read, WorldStore.read_world), "" when it can: it is not opened and nothing is
## written into its folder, the same as missing bundles (audit DATA-4).
var broken := ""
## Seconds played in this world, over all runs.
var played := 0.0


func _init(g) -> void:
	game = g


## Sets the seed, settings and bundles of the world to start (game.world_seed,
## world_options, world_mods) and reads its save if it has one. A saved world keeps the
## bundles it was made with, and those new to it that only add things to make join it;
## a new one takes the set chosen on «Новый мир». A save whose bundles are not all here
## is not opened (`missing`).
func choose_world() -> void:
	if bench_next:
		bench_next = false
		enabled = false
		# The benchmark plays with the game's own settings from the first chunk on (not the tools that only use its world).
		var aside: GDScript = load(BENCH_SETTINGS)
		if aside.next:
			aside.set_aside(game.settings)
		# Every bundle here, whatever «Новый мир» switched off: the same land on every device.
		game.world_mods = Mods.resolve(Mods.all()).order
		game.world_seed = WorldStore.BENCH_SEED
		game.world_options = {}
		return
	if enabled and DirAccess.dir_exists_absolute(WorldStore.root + WorldStore.ASIDE):
		load(WORLD_FILE).mend()
	var current := WorldStore.read_current() if enabled else {}
	game.world_mods = game.settings.world_mods()
	if current.is_empty():
		game.world_seed = game.settings.value("world_seed")
		game.world_options = game.settings.world_options()
	else:
		game.world_seed = int(current.seed)
		game.world_options = WorldStore.settings_of(current)
	if not enabled:
		return
	store = WorldStore.new(WorldStore.world_dir(game.world_seed, game.world_options))
	if not store.exists():
		return
	var opened := store.open_world()
	if opened.error != "":
		broken = opened.error
		Journal.error("save", "cannot read the save %s; it is not opened and its folder is left as it is" % broken, true)
		return
	meta = opened.meta
	if opened.backup:
		Journal.warn("save", "world.json of %s cannot be read: opened world.json.bak, the save before" % store.dir, true)
	missing = Mods.missing(meta)
	if not missing.is_empty():
		push_warning("save %s needs bundles that are not here: %s; it is not opened" % [store.dir, ", ".join(missing)])
		meta = {}
		return
	has_save = true
	# What a save cut off left beside its files is not the save.
	WorldStore.remove_beside(store.dir)
	# The bundles it was saved with, the mods split out of the base game since and the
	# bundles new to it that only add things to make (Mods.of_world); its items and cells
	# are renamed as they load (Items.canon, Mat.remap: the records' `was`).
	game.world_mods = Mods.of_world(meta)
	played = meta.get("played", 0.0)
	Journal.info("save", "save %s: %d chunks, %.0f s played" % [store.dir, store.chunk_count(), played], true)


## Whether the world chosen cannot be opened: bundles missing or its save unreadable
## (the menu says why, main.begin_world does not start it).
func refused() -> bool:
	return not missing.is_empty() or broken != ""


## The folder of the world saved, "" with none.
func world_dir() -> String:
	return store.dir if store != null else ""


## What the world's save said of `key` (its meta: "sky", ...), null for nothing.
func meta_of(key: String) -> Variant:
	return meta.get(key)


## The two characters of the player's in the world when it is to be asked which of them goes on: known once the rest of
## the game is here (SaveGame.two_characters).
func two_characters() -> Dictionary:
	return {}


## Everything written now, as the game is left: nothing was played yet (SaveGame.flush).
func flush() -> void:
	pass
