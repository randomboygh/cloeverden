extends RefCounted
## Where a window's lists were scrolled, kept while another page or window stands in their
## place and put back on return (part of the UI kit, kit.gd): the settings' «Тестирование» under
## «Что нового», the editor's list of records under a record, the book's screens before «Назад»
## (user 2026-12-15: «во всех окнах запоминать позицию скролла … как в книге знаний»).
## `keep(key, lists)` when leaving a page, `restore(key, lists)` when back on it; `put` alone
## scrolls one list to a place that holds once its rows made anew are laid out.

## How many frames after `put` a list is scrolled there again while its rows are laid out (a
## nested container sorts a frame late, a wrapped text a frame later still).
const AGAIN := 3

## Key -> where each of its lists stood (scroll_vertical), in the order given.
var _at := {}


## Notes where every list of `lists` (ScrollContainers) stands now, under `key`.
func keep(key: String, lists: Array) -> void:
	var at: Array[int] = []
	for list: ScrollContainer in lists:
		at.append(list.scroll_vertical)
	_at[key] = at


## Whether something is kept under `key`.
func has(key: String) -> bool:
	return _at.has(key)


## Scrolls `lists` back to where `keep` found them under `key` and forgets it; false (nothing
## moved) when nothing was kept.
func restore(key: String, lists: Array) -> bool:
	if not _at.has(key):
		return false
	var at: Array[int] = _at[key]
	_at.erase(key)
	for i in mini(at.size(), lists.size()):
		put(lists[i], at[i])
	return true


## Forgets what was kept under `key`, or everything when "".
func forget(key := "") -> void:
	if key == "":
		_at.clear()
	else:
		_at.erase(key)


## Scrolls `list` to `y` UI pixels from its top now and again over the next AGAIN frames: rows
## made anew are not laid out yet, and their list, shorter for a frame, would pull it up.
static func put(list: ScrollContainer, y: int) -> void:
	list.scroll_vertical = y
	if list.is_inside_tree() and y > 0:
		_again(list, y, AGAIN)


## Scrolls `list` so that its row `row` is in sight, now and again over the next AGAIN frames: rows made
## anew are not laid out yet (see `put`).
static func see(list: ScrollContainer, row: Control, left := AGAIN) -> void:
	if not is_instance_valid(list) or not is_instance_valid(row) or not list.is_inside_tree() or not list.is_ancestor_of(row):
		return
	list.ensure_control_visible(row)
	if left > 0:
		list.get_tree().process_frame.connect(see.bind(list, row, left - 1), CONNECT_ONE_SHOT)


## One frame later `list` is put at `y` again, `left` times at most.
static func _again(list: ScrollContainer, y: int, left: int) -> void:
	list.get_tree().process_frame.connect(func() -> void:
		if not is_instance_valid(list) or not list.is_inside_tree():
			return
		list.scroll_vertical = y
		if left > 1:
			_again(list, y, left - 1), CONNECT_ONE_SHOT)
