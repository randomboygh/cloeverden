extends RefCounted
## The section of a file on this device (user://*.cfg) that keeps what is of one world and one character in it: the marks of
## the book (BookMarks), the recipe and the needs pinned (PinnedRecipe, Errands), the first day (NextStep).


static func of(game) -> String:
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
