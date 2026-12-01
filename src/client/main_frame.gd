extends "res://src/client/main_world.gd"
## The game's scene, part 5 (see main.gd): the frame's helpers: the world made while
## paused and the server's budget, the body set off in a vessel, footprints, frame statistics.


## Where the player's last footprint was left, and which foot made it.
var last_print := Vector3.ZERO
var left_foot := false
var fps_clock := 0.0

## The vessel and seat the player's body was last set off in (see _set_off).
var _seated := Vector2i.ZERO


## While the game is paused (its menu open) the world goes on being made and built
## around the player, so less is left to build when the game goes on (see
## ChunkStreamer.paused, Runner).
func _build_while_paused() -> void:
	# The tree's signal, so it also comes in the frame a restart takes this scene out.
	if not is_inside_tree():
		return
	if get_tree().paused and link.socket != null:
		# The server goes on: what it sends is taken while the game here is paused.
		link.socket.poll()
	if not get_tree().paused or not ready_to_play or world == null:
		return
	chunks.paused = true
	chunks.run_jobs(_world_made())
	chunks.update_caps()
	_budget_server()


## Tells the server's loop how much of the next frame it may spend making the world.
func _budget_server() -> void:
	if host == null:
		return
	var budgets := chunks.gen_budgets()
	host.runner.near_us = budgets.x
	host.runner.far_us = budgets.y
	host.session.wanted = chunks.wanted()
	host.session.wanted_only = chunks.lagging


## Microseconds the world's making took this frame, for the streamer's budget: the
## server's loop ran before the frame (Runner.take_spent); over a socket the chunks
## that came are restored now, within the same budgets.
func _world_made() -> int:
	if host != null:
		return host.runner.take_spent()
	gen.home = chunks._player_chunk()
	var budgets := chunks.gen_budgets()
	return world_maker.make_chunks(budgets.x, budgets.y)


## Points the player's body the way its vessel points when it takes the oars (boarded,
## launched or handed them), at rest (Body.heading, glide; the server does the same in
## ActionsBoat._set_off); waits for the vessel to be told of.
func _set_off() -> void:
	var seated := Vector2i(character.vessel, character.seat)
	if seated == _seated:
		return
	if character.vessel != 0 and character.seat == 0:
		if not boats.vessels.has(character.vessel):
			return
		player.body.heading = boats.vessels[character.vessel].turn
		player.body.glide = Vector2.ZERO
	_seated = seated


## A boot print every stride on the ground, left and right in turn, none in the water.
func _leave_footprints() -> void:
	tracks.focus = player.position
	if not player.body.on_ground or player.body.water_depth > 0.0:
		last_print = player.position
		return
	var moved := Vector2(player.position.x - last_print.x, player.position.z - last_print.z)
	if moved.length() >= 0.55:
		left_foot = not left_foot
		tracks.leave(player.position, moved, left_foot, true, 1.0)
		last_print = player.position


## Tells the journal the frame statistics every minute (the browser's console on the web).
func _report_fps(delta: float) -> void:
	fps_clock += delta
	if fps_clock >= 60.0:
		fps_clock = 0.0
		Journal.info("perf", "fps %d | %s" % [Engine.get_frames_per_second(), hud.perf.summary().replace("\n", " | ")])
