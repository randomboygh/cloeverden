extends RefCounted
## How many bundles go out with one on the mods pages of «New game» (WorldSetup): with it switched off a new world loses all
## that cannot do without it.

const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

var _leaving := {}
var _dropped := {}


## Of the set `on`, `dropped` left out of it (Mods.resolve).
func _init(on: Array, dropped: Dictionary) -> void:
	_leaving = leaving(on)
	_dropped = dropped


## The name `title` of the row of bundles `these` (one, or a whole mod's) with how many others go out with them in brackets
## (leaving), or, switched off, how many are out for want of them: "Fibre (+202)"; the name alone when no other needs
## them, and for a mod partly on, whose switch turns the rest of it on.
func named(title: String, these: Array) -> String:
	var goes := {}
	var on: int = these.filter(func(b: String) -> bool: return _leaving.has(b)).size()
	if on == these.size():
		for b: String in these:
			goes.merge(_leaving[b])
	elif on == 0 and not these.any(func(b: String) -> bool: return _dropped.has(b)):
		for b: String in _dropped:
			if Mods.why(b, _dropped).back() in these:
				goes[b] = true
	for b: String in these:
		goes.erase(b)
	return Lang.t(title) if goes.is_empty() else "%s (+%d)" % [Lang.t(title), goes.size()]


## The numbers of `named` in the names of `rows` (ChoiceRows.rows) are paler than the names: a label has one colour, so it
## keeps the number's room and a label of its own stands there, on whichever line the number came to.
static func pale(rows: Array) -> void:
	for r: Dictionary in rows:
		var name: Label = r.name
		var at := name.text.rfind(" (+")
		if at < 0:
			continue
		name.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		name.visible_characters = at
		var number := UiStyle.label(name.text.substr(at + 1), UiStyle.MUTED)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name.add_child(number)
		name.draw.connect(_put.bind(name, number, at + 1))


## Puts `number` where letter `at` of `name` stands.
static func _put(name: Label, number: Label, at: int) -> void:
	number.position = name.get_character_bounds(at).position


## The bundles of the set `on` that go out with each one of it, those it holds up in turn too: bundle -> {bundle: true},
## itself among them. Worked out for the whole set at once: a resolve for each would hold a page of them for a second.
static func leaving(on: Array) -> Dictionary:
	Content.universe()
	var kept := {}
	for b in on:
		kept[b] = true
	var held := {}
	for b: String in on:
		var u: Dictionary = Content._universe[b]
		var needs := {}
		for key in u.hard:
			var owners: Array = Content._owners.get(key, []).filter(func(o: String) -> bool: return kept.has(o))
			if owners.size() == 1 and not u.owns.has(key):
				needs[owners[0]] = true
		for need in u.requires:
			for nb in Content._expand_need(need):
				needs[nb] = true
		for need: String in needs:
			held.get_or_add(need, []).append(b)
	var out := {}
	for b: String in on:
		var goes := {b: true}
		var stack := [b]
		while not stack.is_empty():
			for next: String in held.get(stack.pop_back(), []):
				if not goes.has(next):
					goes[next] = true
					stack.append(next)
		out[b] = goes
	return out
