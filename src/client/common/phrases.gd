extends RefCounted
## Lines the client itself says to the player, made of the lines of the language in use.

const Lang := preload("res://src/shared/content/lang.gd")


## The line naming `things` (the values of each for it): by keys[0] one, by keys[1] two, by keys[2] the first two and how
## many more there are; "" for none.
static func naming(keys: Array, things: Array) -> String:
	if things.is_empty():
		return ""
	var said := []
	for t: Array in things.slice(0, 2):
		said.append_array(t)
	if things.size() > 2:
		said.append(things.size() - 2)
	return Lang.line(keys[mini(things.size(), 3) - 1], said)
