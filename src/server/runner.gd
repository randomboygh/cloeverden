extends Node
## The server's loop in the scene tree (plan/architecture/server.md, С2.3): a node under
## the tree's root, not under the client's scene, so the world goes on while the client
## restarts its scene (a server made from the menu, С5). Every frame, before the
## client's own work (process_priority), it ticks the session's steps and has the world
## made around the players (Session.make_chunks) within the budgets the client gives it
## (near_us, far_us), then forgets the far chunks. The steps go at most every `tick`
## seconds (single player: LOCAL_TICK, 20 a second), the time between taken at once, so a
## frame rate above it does not step the rules more often; the world is made every frame.
## In single player the game's pause
## (its menu open) stops the tick but not the making of the world, which reaches
## farther then (PAUSE_ZONE); `held` stops it the same way while the death screen waits
## for a lone player's choice. A server's world never pauses (`pausable`). What each
## step took is kept for the client's statistics (took_us).

const Journal := preload("res://src/shared/log/journal.gd")
const Session := preload("res://src/shared/game/session.gd")

## Microseconds a frame may generate by default: a server without a client to tell it.
const BUDGET_US := 8000
## Seconds of play the things of the world (Session.step_things: fires and lights,
## beds, nature, herds, traps, boats, lines, land, spoiling) are stepped together: they
## go by the game's minutes, and a step every frame cost ~0.5 ms in a phone's browser.
const THINGS_EVERY := 0.5
## Seconds between the steps of the server inside the game (LocalHost; optimization row 22,
## CPU-3B): 20 a second, as a phone that draws 20 frames a second always stepped them, and
## the animals glide between their snapshots as over a socket (RemoteWildlife.smooth).
const LOCAL_TICK := 0.05

var session: Session
## The game's pause stops the tick (single player); false on a server.
var pausable := true
## The tick is stopped as by the pause, the game going on behind (the death screen of a
## lone player, DeathScreen); the world is still made. No effect on a server.
var held := false
## Nobody is on the server and its world waits for the players (ServerMain, Config.wait_empty): the tick is stopped, its
## clock too.
var waiting := false
## The players are in the world: the characters, the animals and the wind step. Before
## that (the world being made ready) only the clock goes.
var playing := false
## Microseconds a frame generation may take: when the chunk being made is within
## Session.NEAR of a player, and when farther (see Session.make_chunks).
var near_us := BUDGET_US
var far_us := BUDGET_US
## Microseconds the last frame spent making the world (take_spent gives them once),
## and what each step of the tick took, by step: "clock", "players", "things", "wildlife",
## "storms", "fires", and "world" for the world made (the server's scene adds its own, ServerLoad.STEPS).
var spent_us := 0
var took_us := {}
## Seconds of play since the things of the world last stepped (THINGS_EVERY).
var _things_delta := 0.0
## Seconds between the steps of the tick: 0 steps every frame (a server keeps its own rate,
## ServerMain.FPS).
var tick := 0.0
## Seconds of play gathered since the last step of the tick (`tick`).
var _tick_delta := 0.0


func _init(s: Session) -> void:
	session = s
	name = "ServerRunner"
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = -10


func _process(delta: float) -> void:
	var paused := waiting or (pausable and (held or (is_inside_tree() and get_tree().paused)))
	took_us.clear()
	if not paused:
		# While everyone sleeps the night goes by fast.
		if playing:
			delta *= session.sleep_speed()
		_tick_delta += delta
	if not paused and _tick_delta >= tick:
		delta = _tick_delta
		_tick_delta = 0.0
		var t := Time.get_ticks_usec()
		Journal.trace("server: clock")
		session.step_clock(delta)
		t = took("clock", t)
		if playing:
			Journal.trace("server: players and things")
			session.step_players(delta)
			t = took("players", t)
			_things_delta += delta
			if _things_delta >= THINGS_EVERY:
				session.step_things(_things_delta)
				_things_delta = 0.0
				t = took("things", t)
			Journal.trace("server: wildlife")
			session.step_wildlife(delta)
			t = took("wildlife", t)
			Journal.trace("server: storms")
			session.step_storms(delta)
			t = took("storms", t)
			Journal.trace("server: fires")
			session.step_fires(delta)
			took("fires", t)
	var t0 := Time.get_ticks_usec()
	Journal.trace("server: make chunks")
	session.make_chunks(near_us, far_us, session.reach() + (Session.PAUSE_ZONE - Session.ZONE if paused else 0))
	session.forget_far()
	# Also while the death screen stands: the sack may need another place by then (Sacks).
	session.sacks.step(Session.Sacks.HELD_US if paused else Session.Sacks.STEP_US)
	if not paused:
		session.board_games.think()
	spent_us += Time.get_ticks_usec() - t0
	took_us["world"] = Time.get_ticks_usec() - t0


## Step `step` of the tick went on since `since` (us): notes what it took; now.
func took(step: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	took_us[step] = now - since
	return now


## The time spent making the world since the last call, and the count starts anew.
func take_spent() -> int:
	var spent := spent_us
	spent_us = 0
	return spent
