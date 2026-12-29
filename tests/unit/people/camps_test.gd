extends "res://tests/unit/test_case.gd"
## The camps a traveller left (Camps, backlog 2о item 10): the records, how far out and how seldom one is laid, that nobody sees
## it come, what stands in it, the note's words and what a save keeps.

const Camps := preload("res://src/shared/game/placed/camps.gd")
const Records := preload("res://src/shared/content/camps.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")

const SIZE := 160


## Stands for the generator of a world whose start is known, `spawn_guess` far to the west.
class Start:
	extends RefCounted
	var spawn_known := true
	var spawn_guess := Vector3i(-6000, 2, 80)


func run() -> void:
	_test_records()
	_test_due()
	_test_laid()
	_test_kept_off()
	_test_ahead()
	_test_note()
	_test_save()


## A session of a level meadow with somebody in its middle: [LocalHost, Session].
func _game() -> Array:
	var w := WorldData.new(40, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
			w.set_natural(x, 1, z, true)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
		w.chunks[key].edited = false
	w.sea_level = 0
	w.track_edits = true
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	s.camps.gen = Start.new()
	var host := LocalHost.new(s)
	host.join()
	host.trust_client()
	host.player.at = Vector3(80.5, 2.0, 80.5) * WorldData.CELL
	host.player.view_half = Vector2(6.0, 6.0)
	return [host, s]


static func _record(id: String) -> Dictionary:
	return Records.ALL.filter(func(r: Dictionary) -> bool: return r.id == id)[0]


func _test_records() -> void:
	_check(Records.on_land().size() == 3 and Records.check().is_empty(), "nothing is wrong with the camps: %s" % [Records.check()])
	_check(Records.ALL.all(func(r: Dictionary) -> bool: return r.far >= 5000 and r.rest >= 4.0),
		"every camp is very far from the start and once a year of the game at most")


func _test_due() -> void:
	var g := _game()
	var c: Camps = g[1].camps
	_check(c.due(Vector2(80, 80)).size() == 3, "far out a camp may be laid")
	_check(c.due(Vector2(-1100, 80)).is_empty(), "nearer to the start than `far` none is")
	c.last = c.clock.now()
	_check(c.due(Vector2(80, 80)).is_empty(), "nor soon after the last one")
	c.clock.day += ceili(4.0 * c.clock.season_length()) + 1
	_check(c.due(Vector2(80, 80)).size() == 3, "four seasons later one may be again")
	c.gen = null
	_check(c.due(Vector2(80, 80)).is_empty(), "a world with no start known has none")


## Each camp laid: its things on their places, the fire cold, the chest with things of its own, a note somewhere.
func _test_laid() -> void:
	for r: Dictionary in Records.on_land():
		var g := _game()
		var s: Session = g[1]
		var y: int = s.camps.fits(r, Vector2i(110, 100))
		_check(y == 2, "%s fits on level ground out of sight (%d)" % [r.id, y])
		var at := Vector3i(110, y, 100)
		# What is drawn anew: a chunk already drawn would keep the empty ground.
		var drawn := {}
		s.actions.cell_changed.connect(func(c: Vector3i) -> void: drawn[Vector2i(c.x, c.z)] = true)
		s.camps.lay(r, at)
		for t: Dictionary in r.things:
			_check(not s.placed.named(t.item, at + Vector3i(t.at[0], 0, t.at[1])).is_empty(), "%s has its %s" % [r.id, t.item])
		_check(s.placed.fires.size() == 1 and not s.placed.fires[0].lit, "the fire of %s is cold" % r.id)
		var chest: Dictionary = s.placed.things.filter(func(e: Dictionary) -> bool: return e.item == "tools:chest")[0]
		var kinds := {}
		var noted := false
		for slot in chest.items.slots:
			if slot != null and slot[0] == "tools:note":
				noted = true
			elif slot != null:
				kinds[slot[0]] = chest.items.count(slot[0])
		_check(kinds.size() >= r.loot_count[0] and kinds.size() <= r.loot_count[1] \
			and kinds.keys().all(func(id: String) -> bool: return kinds[id] <= r.loot[id]), "the chest of %s holds a few simple things: %s" % [r.id, kinds])
		var hung: Array = s.placed.things.filter(func(e: Dictionary) -> bool: return e.item == "tools:note")
		_check(noted == hung.is_empty() and hung.size() == (0 if r.note_at.is_empty() else 1), "the note of %s hangs on its post or lies in the chest" % r.id)
		for b: Dictionary in r.cells:
			_check(s.world.get_cell(at.x + b.from[0], at.y + b.from[1], at.z + b.from[2]) == Mat.index(b.block) \
				and drawn.has(Vector2i(at.x + b.from[0], at.z + b.from[2])), "%s has its blocks, drawn at once" % r.id)
		_check(s.world.drops.values().reduce(func(n: int, l: Array) -> int: return n + l.size(), 0) == r.lies.size(), "what lies about lies there")
		_check(s.camps.last >= 0.0 and s.camps.last_id == r.id and s.camps.due(Vector2(80, 80)).is_empty(), "the next one is a long way off")
		_check(s.camps.fits(r, Vector2i(130, 100)) < 0, "none by another's things")


func _test_kept_off() -> void:
	var g := _game()
	var s: Session = g[1]
	var r := _record("tools:hide_tent_camp")
	_check(s.camps.fits(r, Vector2i(84, 78)) < 0, "none on somebody's screen")
	s.world.set_cell(115, 2, 105, Mat.STONE)
	_check(s.camps.fits(r, Vector2i(110, 100)) < 0, "none on uneven ground")
	_check(s.camps.fits(r, Vector2i(120, 118)) < 0, "none where somebody has changed the land near by")
	s.world.set_cell(20, 1, 20, Mat.WATER)
	_check(s.camps.fits(r, Vector2i(15, 15)) < 0, "none in water")


## One walking on far out has a camp laid ahead of them, only one, and not while they stand.
func _test_ahead() -> void:
	var g := _game()
	var s: Session = g[1]
	var c: Camps = s.camps
	var land: int = Records.Biomes.IDS.find("biomes:meadow")
	for key: Vector2i in s.world.chunks:
		s.world.chunks[key].biome.fill(land)
	c.rng.seed = 5
	for i in 400:
		c.step(Camps.LOOK_EVERY)
	_check(c.last < 0.0, "none for one who stands")
	var home: Vector3 = g[0].player.at
	for i in 4000:
		# To the east and back a little: at each look they have gone east.
		g[0].player.at = home + Vector3((i % 2) * 5.0, 0.0, 0.0) * WorldData.CELL
		c._were[g[0].player] = Vector2(g[0].player.at.x, g[0].player.at.z) / WorldData.CELL - Vector2(5.0, 0.0)
		c.step(Camps.LOOK_EVERY)
	var fires: Array = s.placed.fires
	_check(fires.size() == 1 and fires[0].cell.x > 90, "one camp is laid, ahead of the one who goes: %s" % [fires.map(func(e: Dictionary) -> Vector3i: return e.cell)])


## The traveller's words are said in the reader's language, a player's as they wrote them, and nobody may change them.
func _test_note() -> void:
	var text := Notes.make("tools:note", 0, "[tools.camps.author]", "[tools.camps.note_1]")
	var n := Notes.shown(text)
	_check(not n.author.begins_with("[") and not n.body.begins_with("["), "the traveller's note is read in words: %s" % [n])
	_check(Notes.shown(Notes.make("tools:note", 7, "Mira", "[tools.camps.note_1]")).body == "[tools.camps.note_1]", "a player's words are left as they are")
	var g := _game()
	_check(g[0].player.id != 0 and not Notes.is_writer(g[0].player, text), "no player is its writer")


func _test_save() -> void:
	var a: Camps = _game()[1].camps
	_check(a.to_saved().is_empty(), "nothing to keep before the first")
	a.clock.day = 30
	a.last = 12.5
	a.last_id = "tools:tent_camp"
	var b: Camps = _game()[1].camps
	b.clock.day = 30
	b.from_saved(JSON.parse_string(JSON.stringify(a.to_saved())))
	_check(b.last == 12.5 and b.last_id == "tools:tent_camp", "the day of the last one is kept")
	for broken: Variant in [null, 5, [], ["x", "y"], [INF, ""], [3.0]]:
		var c: Camps = _game()[1].camps
		c.from_saved(broken)
		_check(c.last < 0.0, "a broken record is none: %s" % [broken])
