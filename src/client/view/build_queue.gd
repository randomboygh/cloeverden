extends RefCounted
## When the engine's worker threads have come to what they were given so far. Android's renderer (Mobile) builds a shader's
## code and the driver's programs of it (pipelines) there, as soon as a material or a thing drawn with it is made, seen or
## not, and tells no one when they are ready: a frame that draws with one not yet built stands till it is. So a task that does
## nothing is put behind them: once it has had its turn, all before it are built or under way.

## The task that waits its turn, -1 for none.
var _task := -1


## Whether all given before the first call was come to; asked every frame till then. Asked again after that, it waits anew.
func passed() -> bool:
	if _task < 0:
		_task = WorkerThreadPool.add_task(_nothing, true, "shaders built so far")
		return false
	if not WorkerThreadPool.is_task_completed(_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	return true


static func _nothing() -> void:
	pass
