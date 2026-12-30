extends RefCounted
## The grape vines on the trellises (Vines) as they are drawn: which model each has now, worked out from its record and the
## clock. They grow, ripen and turn by the days with nothing told, so all are looked at every LOOK seconds and those that
## changed are drawn anew. Owned by Props, which tells it of the things as they come and go.

const Vines := preload("res://src/shared/game/placed/vines.gd")

const LOOK := 1.0

var game
var props
## The trellises with a vine, by key: [their record, the end of the model's name each is drawn with].
var _grown := {}
var _wait := 0.0


func _init(g, p) -> void:
	game = g
	props = p


func add(e: Dictionary) -> void:
	if Vines.is_trellis(e) and Vines.grape_on(e) != "":
		_grown[e.key] = [e, look_of(e)]


func remove(key: Vector3i) -> void:
	_grown.erase(key)


## The end of the name of the model trellis `e` is drawn as now ("" bare, and with no clock).
func look_of(e: Dictionary) -> String:
	return "" if game.clock == null or not Vines.is_trellis(e) else Vines.look(e, Vines.stage_by(e, game.clock))


func update(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _grown.is_empty():
		return
	_wait = LOOK
	for g: Array in _grown.values():
		var now := look_of(g[0])
		if now != g[1]:
			g[1] = now
			props.look_changed(g[0])
