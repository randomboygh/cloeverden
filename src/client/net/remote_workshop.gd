extends "res://src/shared/game/workshop.gd"
## The client's copy of the player's workshop (plan/architecture/server.md): the queue,
## the pause and the knowledge as the server's events give them (Protocol.SHOP, YOU).
## It learns nothing itself and makes nothing: the server does; the craft tab reads it
## as it read the workshop before (the stations near and what a recipe waits for are
## read off the copies of the bag and the things placed).

## The server's knowledge has come (the first KNOWLEDGE event): till then the copy knows
## nothing, and what the player has seen is not to be started from it (BookMarks.start).
var knowledge_in := false
## The recipes the last knowledge brought: it comes just before the line that names two of them at most (MessageLog).
var learned: PackedStringArray = []


func _init(by, things, with_rules) -> void:
	super(by, things, with_rules)


## The bag changed: the tab refreshes; what is learned comes from the server.
func _on_bag_changed() -> void:
	changed.emit()


## A skill rose a level: what it opens comes from the server too.
func _on_leveled(_id: String, _level: int) -> void:
	pass


## Counts down the first job between the server's events, so its time and bar move:
## the server sends the queue only when it changes. The job is never finished here;
## the next SHOP event (the job done) replaces it.
func update(delta: float) -> void:
	if paused or queue.jobs.is_empty() or waiting():
		return
	queue.jobs[0].left = maxf(float(queue.jobs[0].left) - delta / _pace(), 0.0)


## Takes the queue and the pause from a SHOP event's `d` (the queue tells `changed`).
func take(d: Dictionary) -> void:
	var p := bool(d.get("paused", false))
	if p != paused:
		paused = p
	if d.get("queue") is Dictionary:
		queue.from_dict(d.queue)


## Takes the knowledge from a KNOWLEDGE event's `d` (what is known, not announced again).
func take_knowledge(d: Dictionary) -> void:
	var had := {}
	for r: Dictionary in knowledge.recipes():
		had[r.id] = true
	knowledge.from_dict(d)
	learned.clear()
	for r: Dictionary in knowledge.recipes() if knowledge_in else []:
		if not had.has(r.id):
			learned.append(r.id)
	knowledge_in = true
	changed.emit()
