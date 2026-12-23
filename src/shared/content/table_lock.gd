extends RefCounted
## What lets worker threads read the content tables and the caches the game fills as it goes
## (ChunkWorkers builds a chunk's meshes and plants off the main thread, optimization row 12a).
## GDScript has no locks of its own: a Dictionary or an Array written by one thread while
## another reads it is a rare crash.
##
## A worker takes its slot for a few columns at a time (`enter`, `leave`). The main thread
## holds every slot while it replaces what the workers read: a reload of the mods' tables
## (`begin_change`, `end_change`: the work started before it is thrown away, see `epoch`),
## or the biomes swapped for a frame's rows of a map (`pause`, `resume`: the workers only
## wait). Caches that grow while the game runs, read by any thread, are guarded by `memo`.
## In a build without threads (the browser) all of it costs a few calls.

## How many workers of the chunks' meshes and plants may read at once (ChunkWorkers): slots 0..SLOTS - 1.
const SLOTS := 2
## The slot of the generator's worker (WorldGen.Away: a new chunk's terrain, optimization row 12b).
const GEN_SLOT := 2

static var _slots: Array[Mutex] = [Mutex.new(), Mutex.new(), Mutex.new()]
## Guards the caches filled as they are asked: Growth._probes, Grass.fairy_ring, the groups
## of the mods' plants (Grass.in_group).
static var memo := Mutex.new()
## Counts the changes of the tables: work begun at another count read the old ones.
static var epoch := 0
## No worker threads at all, as in the browser, whose build has none: `--no-threads` after `--` plays the browser's
## path on a computer (tests/frame_test.gd's run `frame_browser`), a tool sets it as it goes (tools/perf_probe.gd).
static var threads_off := "--no-threads" in OS.get_cmdline_user_args()


## Whether the game may work in threads of its own here: its build has them (not the browser), the device a second
## core. Every user of the engine's WorkerThreadPool asks this (ChunkWorkers, WorldGen, SaveWriter, Journal).
static func threads() -> bool:
	return not threads_off and OS.has_feature("threads") and not OS.has_feature("web") and OS.get_processor_count() >= 2


## A worker takes slot `slot` before it reads the tables; the count of changes it reads at.
static func enter(slot: int) -> int:
	_slots[slot].lock()
	return epoch


static func leave(slot: int) -> void:
	_slots[slot].unlock()


## The main thread keeps the workers out (they wait at their next `enter`) until `resume`.
static func pause() -> void:
	for m in _slots:
		m.lock()


static func resume() -> void:
	for m in _slots:
		m.unlock()


## The tables are about to be replaced: the workers wait, and what they began is stale.
static func begin_change() -> void:
	pause()
	epoch += 1


static func end_change() -> void:
	resume()
