extends RefCounted
## The benchmark's kites (Benchmark, `kites`; the case of the novelties): so many of them flown round the player in a storm,
## each from a hand that is not there (KiteView): their movement, their cords and tails laid anew every frame.

const KiteView := preload("res://src/client/view/models/kite_view.gd")
const Items := preload("res://src/shared/content/items.gd")

## The wind they fly in (Clock.storm_wind: a thunderstorm's), the hands' height and how far round the player they are.
const AIR := 1.8
const HAND := Vector3(0.3, 0.5, 0.0)
const ROUND := 3.0

var _game
var _kite := {}
var _views: Array[KiteView] = []
var _feet: Array[Vector3] = []


## `count` kites round the player of `game`; null where no item is a kite.
static func make(game, count: int) -> RefCounted:
	var ids := Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).get("kite", {}).get("line", 0.0) > 0.0)
	if ids.is_empty():
		return null
	var out := new()
	out._game = game
	out._kite = game.hands.look(ids[0]).kite
	for i in count:
		var to := Vector2.from_angle(TAU * i / count) * ROUND
		out._feet.append(game.player.position + Vector3(to.x, 0.0, to.y))
		var view := KiteView.new()
		game.add_child(view)
		out._views.append(view)
	return out


func step() -> void:
	for i in _views.size():
		_views[i].find_ground(_game.world)
		_views[i].fly(_kite, _feet[i] + HAND, _feet[i], AIR, _game.clock.wind_dir())


func drop() -> void:
	for view in _views:
		view.queue_free()
	_views.clear()
