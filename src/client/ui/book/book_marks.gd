extends RefCounted
## Which entries of the knowledge book (knowledge_book.gd) the player has seen, so the new
## ones carry a dot (decision 200; the craft tab's new recipes too, decision 202): kept on this device in user://book.cfg, a section
## per world and character (a server's address and the player's name, or a world played
## here by its seed and settings). An entry is a mark: "r:<recipe>" known, "a:<recipe>" nearly
## known, "i:<item>" a thing had. An entry is seen once its card was opened or its row (its
## cell in the craft tab) was on the screen (ListSight), in one window for all of them. A
## world the book was never opened in has nothing new: its first look is all old, so a
## character of an old save is not met by a dot on every row. An article that is needed now is new again, read or
## not (`renew`, BookHint). Apart from the dots: the pages opened (`visited`, `page`: a thing's card, an article, a skill's
## page), an old character's none yet; the name that leads to any other in the bag's window carries «?» (ThingLink).

const Content := preload("res://src/shared/content/content.gd")

## Where the marks are kept; the scene tests keep theirs apart (scene_case.gd).
static var path := "user://book.cfg"
## The marks' version: a section kept by an older one is started anew (BookMarks.start), as
## one never opened. Version 1 started a world's marks before its knowledge had come (the
## craft tab is built with the HUD), so a world's every recipe came new and stayed so.
const VERSION := 2

## The marks read from the file, one copy for every window that shows them: file and section -> {read, opened...} (_data).
static var _kept := {}

var _section := ""
## The marks of this world and character (_kept): `read` the keys seen, `opened` whether it was marked before, `renewed` the
## keys made new again and not seen since, `turns` how many times one was, `visited` the pages opened (`page`).
var _data: Dictionary
## The book was opened in this world before, or its marks started (`start`): only then is anything new.
var opened: bool:
	get:
		return _data.opened


func _init(game) -> void:
	_section = section_of(game)
	var at := path + " " + _section
	if _kept.has(at):
		_data = _kept[at]
		return
	_data = {"read": {}, "opened": false, "renewed": {}, "turns": 0, "visited": {}}
	_kept[at] = _data
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section(_section):
		return
	for k in cfg.get_value(_section, "renewed", PackedStringArray()):
		_data.renewed[k] = true
	for id in cfg.get_value(_section, "visited", PackedStringArray()):
		_data.visited[id] = true
	if int(cfg.get_value(_section, "version", 1)) >= VERSION:
		_data.opened = true
		for k in cfg.get_value(_section, "read", PackedStringArray()):
			_data.read[k] = true


## Forgets what was read of the file (Caches.forget_marks).
static func forget() -> void:
	_kept = {}


static func section_of(game) -> String:
	if game.link.join_url != "":
		return "server %s %s" % [game.link.join_url, game.link.player_name]
	# The settings by name, as numbers: a world's options read from its save and those of
	# «Новый мир» name the same section whatever order or number type they came in.
	var keys: Array = game.world_options.keys()
	keys.sort()
	var options := []
	for k in keys:
		# (`start` came later than these sections: a world without a choice keeps its own.)
		if str(k) != "start" or int(game.world_options[k]) != 0:
			options.append([str(k), int(game.world_options[k])])
	return "local %d %d" % [game.world_seed, hash(options)]


func is_new(key: String) -> bool:
	return _data.renewed.has(key) or opened and not _data.read.has(key)


func any_new(keys: PackedStringArray) -> bool:
	for k in keys:
		if is_new(k):
			return true
	return false


## The articles (`guide` records, the tips' topics too) open to knowledge `knows` and not seen yet, ids: the one of
## the event lived through last first. What the dot on the book's button tells of, and what that button opens
## (Hud.open_book): an article comes a few times a day, the rest of the book is new at every find.
func new_articles(knows) -> Array:
	var lived: Array = knows.events.keys()
	# When it opened: at its event, or as a rare phenomenon of its own was met (Knowledge.reads); or when it was needed.
	var opened_at := func(r: Dictionary) -> int:
		return ([r.opens, r.hint_at] + r.get("phenomena", [])).map(func(e: String) -> int: return lived.find(e)).max()
	var out := Content.records("guide").filter(func(r: Dictionary) -> bool: return is_new("g:" + r.id) and knows.reads(r))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var at: int = opened_at.call(a)
		var bt: int = opened_at.call(b)
		return at > bt if at != bt else a.order < b.order)
	return out.map(func(r: Dictionary) -> String: return r.id)


## The page of `what` `id` as `visited` names it: a thing's by its id, an article's or a skill's (Hud.open_book_at) apart
## from them; "" for one that no name leads to.
static func page(what: String, id: String) -> String:
	return id if what == "item" else "g:" + id if what == "guide" else ""


## Whether page `id` (`page`) was opened, in this world by this character.
func visited(id: String) -> bool:
	return _data.visited.has(id)


## Marks every one of `keys` seen, and `opens`, the page opened (`page`), if given, and keeps them, with what another game
## of this device marked meanwhile.
func read_all(keys: PackedStringArray, opens := "") -> void:
	var cfg := _take_file()
	for k in keys:
		_data.read[k] = true
		_data.renewed.erase(k)
	if opens != "":
		_data.visited[opens] = true
	_data.opened = true
	_keep(cfg)


## Makes `key` new again, seen before or not, until it is seen now: an article the player needs at this moment
## (BookHint). It is new before the marks are started too, and their start leaves it so.
func renew(key: String) -> void:
	_data.renewed[key] = true
	_data.turns += 1
	_keep(_take_file())


## How many times something was made new again (renew) since the game started: a book built before that shows no dot of it.
func turns() -> int:
	return _data.turns


## The file of the marks, what it holds as seen in this world added to the marks here.
func _take_file() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(path)
	for id in cfg.get_value(_section, "visited", PackedStringArray()):
		_data.visited[id] = true
	if int(cfg.get_value(_section, "version", 1)) >= VERSION:
		for k in cfg.get_value(_section, "read", PackedStringArray()):
			_data.read[k] = true
	return cfg


## Writes the marks into their file `cfg`. (With no version they are not started: _init.)
func _keep(cfg: ConfigFile) -> void:
	if opened:
		cfg.set_value(_section, "version", VERSION)
		cfg.set_value(_section, "read", PackedStringArray(_data.read.keys()))
	cfg.set_value(_section, "renewed", PackedStringArray(_data.renewed.keys()))
	cfg.set_value(_section, "visited", PackedStringArray(_data.visited.keys()))
	cfg.save(path)


## Marks `key` seen (a recipe chosen in the craft tab), kept at once.
func read(key: String) -> void:
	if is_new(key):
		read_all(PackedStringArray([key]))


## Starts the marks of a world never marked here with everything now in `keys` seen, so an
## old character is not met by a dot on every row; afterwards only what comes is new. Only
## once the world's knowledge has come (RemoteWorkshop.knowledge_in): started before, every
## recipe of the world would be new.
func start(keys: PackedStringArray) -> void:
	if not opened:
		read_all(PackedStringArray(Array(keys).filter(func(k: String) -> bool: return not _data.renewed.has(k))))
