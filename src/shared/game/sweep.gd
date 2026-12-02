extends RefCounted
## A walk over a list a share at a time (GAME-10): the session's slow steps (the beds'
## growth, what the chests hold spoiling) look at what stands near the players every step
## and at the rest only now and then, the whole of it once in `round_seconds` of steps,
## each entry catching up the time gone by since it was last looked at. The list is taken
## anew (`all`) once a walk has gone through it, so what was added since waits for the
## next walk, and an entry taken out since is still handed out: the caller checks it.

## Seconds of steps a whole walk takes.
var round_seconds := 30.0
var _list: Array = []
var _at := 0


func _init(seconds := 30.0) -> void:
	round_seconds = seconds


## The entries to look at in a step of `seconds`: the next share of the list, which
## Callable `all` (-> Array) gives when a walk starts.
func take(all: Callable, seconds: float) -> Array:
	if _at >= _list.size():
		_list = all.call()
		_at = 0
	var n := ceili(_list.size() * clampf(seconds / round_seconds, 0.0, 1.0))
	var out := _list.slice(_at, _at + n)
	_at += n
	return out
