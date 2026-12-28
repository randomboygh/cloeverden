extends RefCounted
## Moving house to another world, a playtest action («Тестирование» → «Мир» → «Переезд», single player only): what
## the player built and set down within `radius` columns (Relocation.gather) and the player with their bag, skills
## and the rest are carried to a new world, to another saved one near where the player was there or its spawn, or
## to the columns typed. `start` gathers, writes the bundle to FILE (a copy to LAST, kept), takes it out of this
## world (unless `keep_copy`), saves, and starts the scene again in the world asked for. That scene reads the
## bundle at once (`read`, before the save's player record is given to the modules), and once the world round the
## player is made (`update`, every frame of play) looks for a place a few candidates a frame (Relocation, the
## player held where they are), sets it all down, builds the chunks again, puts the player where they stood in it,
## checks that every block, thing, light and bed is there, tells the player and the journal, and saves.
## `game` is the Main node.

const Relocation := preload("res://src/shared/game/people/relocation.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The bundle on its way between the worlds, and a copy of the last one (what a check found lost can be looked up),
## beside the worlds' folders (WorldStore.root).
const FILE := "moving.json"
const LAST := "moving_last.json"
## The time the search for a place may take a frame, in microseconds.
const BUDGET_US := 4000
## The player's parts that do not go along: the place and what a server of this world wrote of them.
const LEFT := ["position", "name", "saved"]
## What of the character stays behind: sacks, the place of a fall, a boat, the fire on them.
const CHARACTER_LEFT := ["sacks", "sack_ends", "fell_at", "riding", "vessel", "seat", "burning"]

## The choices of the playtest page (not saved): the radius, whether a copy stays in the old world, where to (0 a new
## world, n the n-th of others()) and the columns typed ("" for none).
static var radius := Relocation.RADIUS
static var keep_copy := false
static var to := 0
static var at_x := ""
static var at_z := ""

var game
## The move coming into this world (read), {} for none.
var coming := {}
## What the check of the last move set down here found (Relocation.check), {} before one.
var report := {}
var _search: Relocation = null
var _hold := Vector3.INF


func _init(g) -> void:
	game = g


## Whether a move comes into the world being loaded (no start camp, no new bag).
func arriving() -> bool:
	return not coming.is_empty()


## The saved worlds a move may go to: every one listed (WorldStore.list_worlds) but the one played.
static func others(seed_value: int, options: Dictionary) -> Array:
	var here := WorldStore.world_dir(seed_value, options)
	return WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.dir != here)


## Moves house as the choices say (see the head of the file); "" when the scene starts again for it, else the key of
## why it cannot.
func start() -> String:
	if game.host == null or game.link.join_url != "" or game.session == null or not game.ready_to_play:
		return "[moving_only_in_single_player]"
	if not game.settings.may_cheat():
		return "[cheats_you_may_not]"
	var dest := {"fresh": to == 0}
	if to == 0:
		dest.seed = randi_range(1, 999999999)
		dest.settings = game.world_options.duplicate()
	else:
		var list := others(game.world_seed, game.world_options)
		if to > list.size():
			return "[moving_no_such_world]"
		dest.seed = list[to - 1].seed
		dest.settings = list[to - 1].settings
	var cell: Variant = typed_column(at_x, at_z)
	dest.at = [cell.x, cell.y] if cell != null else null
	var center := Vector3i((game.player.position / WorldData.CELL).floor())
	var b := Relocation.gather(game.world, game.session.placed, center, radius, game.host.player_id())
	var origin := Vector3(b.origin[0], b.origin[1], b.origin[2])
	var off: Vector3 = game.player.position / WorldData.CELL - origin
	b.player = carried(game.save.player_parts())
	b.by = game.host.player_id()
	b.stood = [off.x, off.y, off.z]
	b.to = dest
	b.from = {"seed": game.world_seed, "settings": game.world_options}
	b.kept = keep_copy
	var text := JSON.stringify(b)
	if not _write(_path(FILE), text):
		return "[moving_could_not_write]"
	_write(_path(LAST), text)
	if not keep_copy:
		Relocation.take_out(game.world, game.session.placed, b)
	Journal.info("world", "moving %s from world %d to %s world %d%s" % [b.counts, game.world_seed,
		"a new" if dest.fresh else "the saved", dest.seed, " at %s" % [dest.at] if dest.at != null else ""], true)
	if dest.fresh:
		game.save.replace_world(dest.seed, dest.settings)
	else:
		game.save.switch_world(dest.seed, dest.settings)
	game.restart()
	return ""


## The player's parts `parts` (SaveGame.player_parts) as they go to the other world: without what stays (LEFT), whose this
## world is (OwnPlayer), the places discovered, the lands come to and what of the character is of this world
## (CHARACTER_LEFT). The map with its markers stays with this world (MapKeeper).
static func carried(parts: Dictionary) -> Dictionary:
	var out := parts.duplicate(true)
	for k: String in LEFT + OwnPlayer.MARKS:
		out.erase(k)
	if out.get("character") is Dictionary:
		for k: String in CHARACTER_LEFT:
			out.character.erase(k)
	# The places discovered and the lands come to (Knowledge.places, lands) are this world's too, and so are the
	# seconds the queue goes by (Workshop.up_to).
	if out.get("knowledge") is Dictionary:
		out.knowledge.erase("places")
		out.knowledge.erase("lands")
	if out.get("crafting") is Dictionary:
		out.crafting.erase("up_to")
	return out


## The column typed as `x` and `z` (whole numbers, or the two numbers of a line like "x -2627, y -1974" in `x`),
## null when there are not two numbers or they are past a million.
static func typed_column(x: String, z: String) -> Variant:
	var found := []
	var re := RegEx.create_from_string("-?\\d+")
	for text: String in [x, z]:
		for m in re.search_all(text):
			found.append(int(m.get_string()))
	if found.size() < 2 or absi(found[0]) > 1000000 or absi(found[1]) > 1000000:
		return null
	return Vector2i(found[0], found[1])


## Reads the move coming into the world chosen (SaveGame.read_player has run): its bundle when FILE is for this
## world, the player's record then made of the parts it carries over the ones of here (the place: the columns typed,
## else the one saved here, else the spawn). What is the player's goes by their number here (OwnPlayer).
func read() -> void:
	if not FileAccess.file_exists(_path(FILE)):
		return
	var b: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path(FILE)))
	if not (b is Dictionary and b.get("to") is Dictionary and b.get("format") == float(Relocation.FORMAT)):
		Journal.warn("world", "the move's file cannot be read: left as it is")
		return
	var dest: Dictionary = b.to
	if WorldStore.world_dir(int(dest.seed), WorldStore.settings_of(dest)) != WorldStore.world_dir(game.world_seed, game.world_options):
		return
	coming = b
	var was := [int(b.get("by", 0))]
	OwnPlayer.renumber({"placed": b.things}, was, game.save.own_id)
	OwnPlayer.renumber_player(b.player, was, game.save.own_id)
	var here: Dictionary = game.save.player_record
	var record := here.duplicate()
	for k: String in b.player:
		record[k] = b.player[k]
	if dest.at is Array:
		record.position = [(float(dest.at[0]) + 0.5) * WorldData.CELL, 40.0, (float(dest.at[1]) + 0.5) * WorldData.CELL]
	game.save.player_record = record
	game.save.no_camp = true
	Journal.info("world", "a move comes into world %d: %s" % [game.world_seed, b.counts], true)


## Every frame of play: sets the move coming down once the place is found (see the head of the file).
func update() -> void:
	if coming.is_empty():
		return
	if _search == null:
		var c := Vector3i((game.player.position / WorldData.CELL).floor())
		var target := Vector2i(c.x, c.z)
		if coming.to.at is Array:
			target = Vector2i(int(coming.to.at[0]), int(coming.to.at[1]))
		_search = Relocation.new(game.world, game.session.placed, coming, target)
		_hold = (Vector3(target.x, Relocation.top_at(game.world, target.x, target.y) + 1, target.y) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
		game.hud.toast("[moving_looking_for_a_place]")
	_hold_player()
	if not _search.step(BUDGET_US):
		return
	_set_down()


## The player held over the target while the place is looked for (the world under them may change).
func _hold_player() -> void:
	game.character.teleport(_hold)
	game.host.place(_hold)


## The bundle set down where the search found (at the target, the ground reshaped, when it found none), checked, the
## player put where they stood, told; the bundle's file deleted (its copy LAST stays), the world saved.
func _set_down() -> void:
	var b := coming
	coming = {}
	var at := _search.at
	if not _search.found:
		var t := _search.target
		at = Vector3i(t.x, Relocation.top_at(game.world, t.x, t.y) + 1, t.y)
	var t0 := Time.get_ticks_msec()
	var changed := Relocation.apply(game.world, game.session.placed, b, at)
	for c: Vector3i in changed:
		game.chunks.on_cell_changed(c)
	var got := Relocation.check(game.world, game.session.placed, b, at)
	got.at = at
	report = got
	var stood: Array = b.get("stood", [0.0, 1.0, 0.0])
	var p := Vector3(at) + Vector3(stood[0], stood[1], stood[2])
	# Where they stood may be under the ground there (off the ground carried): on top of it then.
	var c := Vector3i(p.floor())
	p.y = maxf(p.y, Relocation.stand_over(game.world, c))
	p *= WorldData.CELL
	game.character.teleport(p)
	game.host.place(p)
	DirAccess.remove_absolute(_path(FILE))
	var summary := "blocks %s, things %s (inside %s), lights %s, beds %s" % [got.blocks, got.things, got.items, got.lights, got.fields]
	if got.ok:
		Journal.info("world", "set down at %s (score %.2f, %d places tried, %d ms): all there: %s" % [at, _search.score,
			_search.tried, Time.get_ticks_msec() - t0, summary], true)
		game.hud.toast(Lang.line("[moved_all_d_blocks_d]", [got.blocks[0], got.things[0], got.items[0]]))
	else:
		Journal.warn("world", "set down at %s: lost some: %s; %s" % [at, summary, "; ".join(got.lost)], true)
		game.hud.toast(Lang.line("[moving_lost_d_blocks_d]", [got.blocks[1] - got.blocks[0], got.things[1] - got.things[0],
			got.items[1] - got.items[0]]))
	_search = null
	game.save.flush()


static func _path(name: String) -> String:
	return WorldStore.root + "/" + name


static func _write(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(WorldStore.root)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		Journal.error("world", "cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(text)
	return true
