extends RefCounted
## The game's scripts in the order the main menu's own scene compiles them behind the menu (src/client/rest.gd): each after
## every one it names, first those the menu's scene is made of, then what Main needs, then what the windows and the editors
## of the menu bring besides. tools/content_cache.gd writes it before every export as three scripts beside project.godot
## (Rest.ORDER, NAMES, LOOP; git keeps none of them): the list, and the two that keep the engine from reading a script
## again for each one that names it. A game run from its folder has none and loads the rest in groups, when it is asked for.

const Rest := preload("res://src/client/rest.gd")
const START := "res://src/client/start.gd"
const MAIN := "res://src/client/main.gd"
## The menu's windows and editors are named here by their paths, the first to be opened first.
const MENU := "res://src/client/ui/menu/menu_pages.gd"
## What the scripts of this device name by its path is loaded ahead too when it lies here: a server's own scripts and the
## test worlds' plans wait until they are asked for.
const BY_PATH := "res://src/client/"


## The scripts in order: `list` of [path, its lines], how many of them the menu's own scene is made of (`own`: those the
## rest names, the only ones worth keeping) and how many are there once Main has all it needs (`main`, `own` included).
static func made() -> Dictionary:
	var links := {}
	var own: Array = []
	_add(START, links, own)
	var rest: Array = []
	for row: Array in own:
		# What those name by path for Main's sake (the icons the menu never draws).
		if not row[0] in [START, MENU]:
			for other: String in links[row[0]].by_path:
				_add(other, links, rest)
	_add(MAIN, links, rest)
	var main := rest.size()
	var at := 0
	var by_path: Array = links[MENU].by_path.duplicate()
	while at < rest.size() or not by_path.is_empty():
		while not by_path.is_empty():
			_add(by_path.pop_front(), links, rest)
		if at < rest.size():
			by_path = links[rest[at][0]].by_path.duplicate()
			at += 1
	var named := {}
	for row: Array in rest:
		for other: String in links[row[0]].needs:
			named[other] = true
	own = own.filter(func(row: Array) -> bool: return named.has(row[0]))
	return {"list": own + rest, "own": own.size(), "main": own.size() + main}


## Puts script `path` after everything it names (a script that names one already on its way here comes before it).
static func _add(path: String, links: Dictionary, list: Array) -> void:
	if links.has(path):
		return
	links[path] = _links(path)
	for other: String in links[path].needs:
		_add(other, links, list)
	list.append([path, links[path].lines])


## The scripts `path` cannot be compiled without (`needs`: preloaded or extended), those of BY_PATH it names besides
## (`by_path`) and its lines.
static func _links(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var out := {"needs": [], "by_path": [], "lines": text.count("\n")}
	var named := RegEx.create_from_string("(preload\\(|^extends )?\"(res://[^\"]+\\.gd)\"")
	for line: String in text.split("\n"):
		if not ".gd\"" in line or line.strip_edges().begins_with("#"):
			continue
		for m in named.search_all(line):
			var other := m.get_string(2)
			if m.get_string(1) != "":
				out.needs.append(other)
			elif other.begins_with(BY_PATH) and FileAccess.file_exists(other):
				out.by_path.append(other)
	return out


## Writes the three scripts into folder `dir`; how many scripts are in the list, or -1.
static func write(dir := "res://") -> int:
	var order := made()
	var rows := PackedStringArray()
	var names := PackedStringArray()
	for i in order.list.size():
		rows.append("%s %d" % order.list[i])
		names.append("const N%d := preload(\"%s\")" % [i, order.list[i][0]])
	var files := {
		Rest.ORDER: "const OWN := %d\nconst MAIN := %d\nconst LIST := \"%s\"\n" % [order.own, order.main, "\\n".join(rows)],
		Rest.NAMES: "const LOOP := preload(\"%s\")\n%s\n" % [dir.path_join(Rest.LOOP), "\n".join(names)],
		Rest.LOOP: "const NAMES := preload(\"%s\")\n" % dir.path_join(Rest.NAMES)}
	for file: String in files:
		var f := FileAccess.open(dir.path_join(file), FileAccess.WRITE)
		if f == null:
			printerr("cannot write %s" % dir.path_join(file))
			return -1
		f.store_string("extends RefCounted\n## Written by tools/script_order.gd before an export, read by src/client/rest.gd.\n" + files[file])
		f.close()
	return order.list.size()
