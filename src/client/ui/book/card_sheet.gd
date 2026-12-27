extends SubViewport
## Small pictures of cards on one sheet: each is drawn once by the card's own shader (CardFace) and stays, a few a
## frame, for a card drawn anew every frame is only for the one looked at (CardStage). The album's page and the ladder
## of a card's grades show parts of the sheet (`at`), at a pixel of the screen each, by `material()`.

const CardFace := preload("res://src/client/ui/book/card_face.gd")
const CardNames := preload("res://src/client/ui/book/card_names.gd")
## How the small cards are turned: a little aside, so their depth is seen.
const TURN := Vector3(0.05, -0.12, 0.0)
## How many are drawn in a frame: the pictures are read as they are first needed.
const A_FRAME := 2

## What waits to be drawn: [place, card, grade, parts, the row of its name] each.
var _queue: Array = []
var _faces: Array[CardFace] = []
var _wipes: Array[ColorRect] = []
var _names := CardNames.new()
var _cell := Vector2i.ONE
var _across := 1


func _init() -> void:
	disable_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_names)
	# What stood in a place before is wiped out: its colour and its alpha times nothing.
	var nothing := CanvasItemMaterial.new()
	nothing.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	for i in A_FRAME:
		var wipe := ColorRect.new()
		wipe.color = Color(0, 0, 0, 0)
		wipe.material = nothing
		add_child(wipe)
		_wipes.append(wipe)
		var f := CardFace.new()
		f.turn = TURN
		add_child(f)
		_faces.append(f)
	_show(0)


## An empty sheet of `count` places, each `cell` pixels of the screen; `names`: the cards' names, a place each.
func lay(count: int, cell: Vector2, names: Array) -> void:
	_cell = Vector2i(cell.ceil()).max(Vector2i.ONE)
	_across = maxi(1, ceili(sqrt(count * cell.y / maxf(cell.x, 1.0))))
	size = Vector2i(_cell.x * _across, _cell.y * maxi(1, ceili(count / float(_across))))
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	# Empty in this very frame: a picture of a new size holds whatever the memory did, on a phone rubbish.
	_show(0)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_queue.clear()
	_names.write(names)
	for f in _faces:
		f.size = _cell
		# On a screen of few pixels a cell of the card is smaller than one of them.
		f.samples(4)


## Draws card `card` (a record) in grade `grade` in place `i` in one of the coming frames, `parts` of it when it is a
## sketch not whole yet; its name is that of place `row` (of the same place at -1).
func put(i: int, card: Dictionary, grade: int, parts := 4, row := -1) -> void:
	_queue.append([i, card, grade, parts, i if row < 0 else row])


## The part of the sheet place `i` takes.
func at(i: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = get_texture()
	t.region = Rect2(Vector2(_place(i)), _cell)
	return t


## What the parts are shown with: their colours are already times their alpha.
static func over() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return m


## Is everything asked for drawn?
func done() -> bool:
	return _queue.is_empty()


func _place(i: int) -> Vector2i:
	return Vector2i(i % _across * _cell.x, i / _across * _cell.y)


func _show(n: int) -> void:
	for i in A_FRAME:
		_faces[i].visible = i < n
		_wipes[i].visible = i < n


func _process(_delta: float) -> void:
	if _queue.is_empty():
		return
	var n := mini(A_FRAME, _queue.size())
	for i in n:
		var q: Array = _queue.pop_front()
		_wipes[i].position = _place(q[0])
		_wipes[i].size = _cell
		_faces[i].position = _place(q[0])
		_faces[i].moment = 1.1 + q[0] * 0.37
		_faces[i].show_card(q[1], q[2], _names, q[4], q[3])
	_show(n)
	render_target_update_mode = SubViewport.UPDATE_ONCE
