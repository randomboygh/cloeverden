extends RefCounted
## Which entries of the knowledge book (knowledge_book.gd) the player has seen, so the new
## ones carry a quiet dot (decision 200; the craft tab's new recipes too, decision 202): kept on this device in user://book.cfg, a section
## per world and character (a server's address and the player's name, or a world played
## here by its seed and settings). An entry is a mark: "r:<recipe>" known, "a:<recipe>" one
## thing short, "i:<item>" a thing had. Closing the book marks everything in it seen. A
## world the book was never opened in has nothing new: its first look is all old, so a
## character of an old save is not met by a dot on every row.

const PATH := "user://book.cfg"

var _section := ""
var _read := {}
## The book was opened in this world before.
var _opened := false


func _init(game) -> void:
	_section = section_of(game)
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK and cfg.has_section(_section):
		_opened = true
		for k in cfg.get_value(_section, "read", PackedStringArray()):
			_read[k] = true


static func section_of(game) -> String:
	if game.link.join_url != "":
		return "server %s %s" % [game.link.join_url, game.link.player_name]
	return "local %d %d" % [game.world_seed, hash(game.world_options)]


func is_new(key: String) -> bool:
	return _opened and not _read.has(key)


func any_new(keys: PackedStringArray) -> bool:
	for k in keys:
		if is_new(k):
			return true
	return false


## Marks every one of `keys` seen and keeps them, with what another window (the craft tab,
## the book) marked meanwhile.
func read_all(keys: PackedStringArray) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for k in cfg.get_value(_section, "read", PackedStringArray()):
		_read[k] = true
	for k in keys:
		_read[k] = true
	_opened = true
	cfg.set_value(_section, "read", PackedStringArray(_read.keys()))
	cfg.save(PATH)


## Marks `key` seen (a recipe chosen in the craft tab), kept at once.
func read(key: String) -> void:
	if is_new(key):
		read_all(PackedStringArray([key]))


## Starts the marks of a world never marked here with everything now in `keys` seen, so an
## old character is not met by a dot on every row; afterwards only what comes is new.
func start(keys: PackedStringArray) -> void:
	if not _opened:
		read_all(keys)
