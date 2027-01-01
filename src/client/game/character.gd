extends "res://src/shared/game/player/character.gd"
## The player's character on this device: the client's copy of the one on the server
## (Player in src/server, fed by the server's events through Mirror: the bag, the body's
## state, death), and the one who acts for what the client reads of the rules itself
## (the cursor's preview): the body is the player's node, the hands are the controls'.
## It runs no rule: what it speaks (say) and a death (the player hidden behind the
## death screen, DeathScreen) come from the server. The playtest page can take them to
## any column (go_to_column). `game` is the Main node.

const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## What the server says that is felt too (Vibration): its template, and the pattern.
const FELT := {"[the_bag_is_full]": "full", "[the_bag_is_full_the]": "full", "[broke]": "broke"}

var game
## The number the world knows the player by (ServerLink.my_id), 0 before one is told: by it the rules read here tell whose
## animal, land or thing is in front, as the server does of its own.
var id: int:
	get:
		return game.link.my_id(0) if game != null and game.link != null else 0
## The column the player was taken to, held there until its chunk is made; else null.
var arriving: Variant = null
## When the jump button last asked to leap off the vessel (Protocol.VESSEL_JUMP, msec, -1
## none): the move the server makes within LEAP_WAIT is drawn as the leap (teleport).
var _leap_asked := -1
var _jump_was := false
const LEAP_WAIT := 1500
## A move farther than this (cells) is no leap off a vessel.
const LEAP_MOST := 4.0


func _init(g) -> void:
	super()
	game = g
	inventory.copied = true


func _where() -> Vector3:
	return game.player.position


## Says `text` under the clock at once.
func say(text: String) -> void:
	var key := text
	if text.begins_with(Lang.LINE):
		var parts: Variant = JSON.parse_string(text.substr(Lang.LINE.length()))
		key = str(parts[0]) if parts is Array and not parts.is_empty() else ""
	if game.get("controls") != null:
		# A full bag is the locked button's own affair: it says where it takes it, or why it stops.
		var lock = game.controls.get("work_lock")
		if lock != null and lock.speaks_for(key):
			return
	game.hud.toast(text)
	if FELT.has(key):
		Vibration.play(game, FELT[key])
	# A tool broken in the hand is heard too.
	if key == "[broke]" and game.sound != null:
		game.sound.play("tool_break")


## Takes the state a YOU event gives (see PlayerLink.flush): the bag, the body's state,
## death and the life's statistics, home and the other places to come back at, where
## things were thrown.
func take(d: Dictionary) -> void:
	var was_dead := is_dead()
	var sack: Variant = death.get("sack")
	if d.get("vitals") is Array:
		take_vitals(d.vitals)
	if d.get("state") is Dictionary:
		from_dict(d.state)
	if d.get("home") is Vector3:
		home = d.home
	if d.get("respawns") is Array:
		respawns.clear()
		for r in d.respawns:
			if r is Array and r.size() == 2 and r[0] is String and r[1] is Vector3:
				respawns.append(r)
	held_back.clear()
	for p in d.get("held_back", []):
		if p is Vector3:
			held_back.append(p)
	if is_dead() and not was_dead:
		_fell()
		game.save.flush()
	# The bag last: its `changed` tells the state changed (see _on_bag_changed), once.
	if d.get("inventory") is Dictionary:
		inventory.from_dict(d.inventory)
	elif is_dead() != was_dead or death.get("sack") != sack:
		# Their sack may go on to dry ground while they lie dead (Sacks): hidden there too (Props).
		state_changed.emit()


func outfit_count() -> int:
	return outfits.size()


## Whether what is worn is one of the outfits remembered.
func wears_outfit() -> bool:
	return outfits.any(func(o: Dictionary) -> bool: return Outfits.is_on(inventory, o))


## What hurt the character last, so what they died of (Vitals.hurt_by).
func died_of() -> String:
	return str(vitals.hurt_by)


## Takes the body's state a VITALS event gives.
func take_vitals(v: Array) -> void:
	if v.size() < 10:
		return
	vitals.health = float(v[0])
	vitals.satiety = float(v[1])
	vitals.stamina = float(v[2])
	vitals.hunger = bool(v[3])
	vitals.hurt_by = str(v[4])
	vitals.warmth = float(v[5])
	vitals.wet = float(v[6])
	vitals.water = float(v[7])
	vitals.energy = float(v[8])
	vitals.asleep = bool(v[9])
	vitals.visions = float(v[10]) if v.size() > 10 else 0.0
	if v.size() > 12:
		vitals.most = float(v[11])
		vitals.extra = float(v[12])
	vitals.sway = float(v[13]) if v.size() > 13 else 0.0
	vitals.spores = float(v[14]) if v.size() > 14 else 0.0
	if v.size() > 16:
		vitals.air = float(v[15])
		vitals.air_most = float(v[16])


func _fell() -> void:
	if game.hud.bag_open():
		game.hud.toggle_bag()


## Takes the player to column `cell` (the playtest page) once the world there is built
## (Trip): the player goes on meanwhile.
func travel_to_column(cell: Vector2i) -> void:
	if game.trip.going():
		return
	game.hud.toast("[getting_the_place_ready]")
	game.trip.go(Vector3(cell.x + 0.5, 0.0, cell.y + 0.5) * CELL, go_to_column.bind(cell))


## Takes the player to column `cell` (the playtest page): over the ground as the
## generator lays it out, held there until the chunk is made, then onto level grass
## near it (see WorldGen.find_spawn), or onto the water where there is none.
func go_to_column(cell: Vector2i) -> void:
	var lay: Dictionary = game.gen.lay_out(cell.x, cell.y, 1, 1)
	var y := maxi(int(lay.heights[0]), int(lay.water[0])) + 2
	game.player.position = Vector3(cell.x + 0.5, y, cell.y + 0.5) * CELL
	body.velocity_y = 0.0
	arriving = cell
	game.view.look_at_player()
	# On a server the body is put there by a cheat (Settings.send_cheats, Cheats «at»).
	game.settings.send_cheats({"at": game.player.position})


## The copy runs no rule (the server does); it only puts the player down where
## go_to_column took them.
func update(delta: float) -> void:
	if arriving != null:
		_arrive()
	_sneeze_here(delta)


## A cold's sneeze on the player's own figure: the server sneezes for the others to see
## (Gestures.sneeze) and does not tell this client its own, so the figure keeps gaps of its own
## of the same length (Illnesses.sneeze_gap), not breaking off another gesture.
func _sneeze_here(delta: float) -> void:
	var r := Illnesses.get_record(vitals.cold_illness) if vitals.cold_sick > 0.0 else {}
	var gap := Illnesses.sneeze_gap(r, randf()) if not r.is_empty() else 0.0
	if gap <= 0.0:
		_sneeze_in = 0.0
		return
	if _sneeze_in <= 0.0:
		_sneeze_in = gap
		return
	_sneeze_in -= delta
	if _sneeze_in > 0.0:
		return
	_sneeze_in = gap
	var p = game.player
	if p != null and p.gesture == "" and not p.dead and not vitals.asleep and not body.swimming:
		p.set_gesture(Gestures.SNEEZE.name)


## Holds the player over the column go_to_column took them to until its chunk is made,
## then puts them down.
func _arrive() -> void:
	var cell: Vector2i = arriving
	var c: WorldData.Chunk = world.chunk_at(cell.x, cell.y)
	if c == null or not c.final:
		game.player.position = Vector3(cell.x + 0.5, game.player.position.y / CELL, cell.y + 0.5) * CELL
		body.velocity_y = 0.0
		return
	arriving = null
	var spot: Vector3i = WorldGen.find_spawn(world, Vector3i(cell.x, 0, cell.y))
	if spot.y < world.size_y - 1:
		game.player.position = (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * CELL
	_last_at = Vector3.INF
	game.view.look_at_player()
	game.settings.send_cheats({"at": game.player.position})


## The jump button afloat (`held` while it is pressed in play): asks once a press to leap
## off the vessel sat in (ActionsBoat.jump_off).
func jump_off(held: bool) -> void:
	if held and not _jump_was and vessel != 0:
		_leap_asked = Time.get_ticks_msec()
		game.net.request(Protocol.VESSEL_JUMP, [])
	_jump_was = held


## Puts the body at `at` (world units) at once, the view with it; the move a leap off a
## vessel asked for (jump_off) is drawn as a leap there, the view following.
func teleport(at: Vector3) -> void:
	var from: Vector3 = game.player.position
	game.player.position = at
	body.velocity_y = 0.0
	if _leap_asked >= 0 and Time.get_ticks_msec() - _leap_asked < LEAP_WAIT and from.distance_to(at) < LEAP_MOST * CELL:
		_leap_asked = -1
		game.player.leap_from(from)
		return
	game.view.jump_to_player()


# --- What the rules ask of the one who acts (see WorldActions) ----------------------

## The cell the feet are in.
func feet() -> Vector3i:
	return game.controls.feet()


## The column step the body faces (one of 8 ways).
func facing_step() -> Vector2i:
	return game.controls.step()


func moving() -> bool:
	return game.player.steering()


func overlaps_cell(cell: Vector3i) -> bool:
	return game.player.overlaps_cell(cell)


## The item in the hand in use, "" for nothing.
func held() -> String:
	return game.controls.held()


func in_hands() -> Array:
	return game.controls.hands


## The record of what the hand in use holds as a tool (see Tools.of).
func tool() -> Dictionary:
	return game.controls.tool_record()


## The brush blocks are placed with (one of Tools.BRUSHES).
func brush() -> Dictionary:
	return game.controls.brush_record()


## A swing of the tool in use wears it on the server (Player.use_tool); the copy's
## tools wear by its events.
func use_tool() -> void:
	pass
