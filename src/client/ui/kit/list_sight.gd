extends Node
## What the player saw of a scrolled list: of its parts with a mark (rows, cells; `watch`, by key) those that stood in
## the list's view while its window showed. A mark goes out once what it stands on was seen (kit.md, «Dots»), and not
## under the player's eyes: the window asks what was seen (`take`) as the list goes, another tab or kind picked or the
## window closed. A look is taken every EVERY seconds: what flies past in a fling, or a list opened and shut at once,
## is not seen.
##
## `ListSight.new(list)` adds itself to the list (a ScrollContainer lays out Controls alone) and goes with it.

const EVERY := 0.2

var _list: Control
## The marked parts not seen yet: key -> its Control.
var _parts := {}
## The keys seen since the last `take`.
var _seen := {}
var _wait := 0.0


func _init(list: Control) -> void:
	_list = list
	name = "ListSight"
	set_process(false)
	list.add_child(self)


## The marked parts of the list now, `parts` (key -> Control), in place of those before; what was seen of those is
## kept till `take`.
func watch(parts: Dictionary) -> void:
	if not is_processing():
		_wait = EVERY
	_parts = parts.duplicate()
	for key: Variant in _seen:
		_parts.erase(key)
	set_process(not _parts.is_empty())


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		look()


## Notes the parts whose middle stands in the list's view now.
func look() -> void:
	if not _list.is_visible_in_tree():
		return
	var view := _list.get_global_rect()
	for key: Variant in _parts.keys():
		var part: Variant = _parts[key]
		if not is_instance_valid(part):
			_parts.erase(key)
		elif part.is_visible_in_tree() and view.has_point(part.get_global_rect().get_center()):
			_seen[key] = true
			_parts.erase(key)
	if _parts.is_empty():
		set_process(false)


## The keys seen since the last call, which forgets them; of `among` alone where some are given.
func take(among := []) -> Array:
	var out := _seen.keys().filter(func(key: Variant) -> bool: return among.is_empty() or key in among)
	for key: Variant in out:
		_seen.erase(key)
	return out
