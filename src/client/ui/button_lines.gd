extends VBoxContainer
## The square buttons along the top of the screen, on its right (HudLayout: statistics, testing, chat,
## gestures, the knowledge book, the bag, the menu): in one line where it has the room (`fit`), else in
## lines of about as many each, one under another, their right ends together, the last buttons (the bag
## and the menu) in the first line (a server's chat and gestures on a phone held upright with a large
## interface).

## The room between two buttons and between two lines, in UI pixels.
const GAP := 6

## The buttons in their order, left to right in one line.
var _buttons: Array[Control] = []
## The lines, the first on top; made as they are needed, hidden while empty.
var _lines: Array[HBoxContainer] = []


func _init() -> void:
	add_theme_constant_override("separation", GAP)
	_line(0)


## Adds button `b` at the right end.
func add(b: Control) -> void:
	_buttons.append(b)
	_line(0).add_child(b)


## Puts the buttons shown into as few lines as let the first be no wider than `room` (two buttons
## at least), of about as many buttons each.
func fit(room: float) -> void:
	var shown := _buttons.filter(func(b: Control) -> bool: return b.visible)
	var side := 0.0
	for b: Control in shown:
		side = maxf(side, b.get_combined_minimum_size().x)
	var most := maxi(floori((room + GAP) / (side + GAP)), 2)
	var each := shown.size() if shown.size() <= most else clampi(ceili(shown.size() / 2.0), 2, most)
	# From the right end on: a hidden button goes with the one right of it.
	var of := []
	var after := 0
	for i in range(_buttons.size() - 1, -1, -1):
		of.push_front(floori(maxi(after if _buttons[i].visible else after - 1, 0) / float(maxi(each, 1))))
		if _buttons[i].visible:
			after += 1
	for i in _buttons.size():
		if _buttons[i].get_parent() != _line(of[i]):
			_share(of)
			break
	for line in _lines:
		line.visible = line.get_children().any(func(b: Control) -> bool: return b.visible)


## Each button into its line (`of`, by the button), in their order.
func _share(of: Array) -> void:
	for b in _buttons:
		b.get_parent().remove_child(b)
	for i in _buttons.size():
		_line(of[i]).add_child(_buttons[i])


## How wide the first line is, in UI pixels.
func first_width() -> float:
	return _line(0).get_combined_minimum_size().x


func _line(n: int) -> HBoxContainer:
	while _lines.size() <= n:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", GAP)
		line.alignment = BoxContainer.ALIGNMENT_END
		_lines.append(line)
		add_child(line)
	return _lines[n]
