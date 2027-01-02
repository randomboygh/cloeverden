extends RefCounted
## The client's copies of what the server holds (plan/architecture/server.md): the
## player's character (the bag, the body's state, death) and workshop, the things placed
## on cells, the clock and the animals, fed by the server's events (Protocol.YOU, VITALS, EFFECTS,
## KNOWLEDGE, SKILLS, SHOP, SAY, MADE, DROPS, TELEPORT, KNOCK, PUSH; PROPS, PROP, PROP_GONE,
## PROP_LIT, PROP_OPENED, PROP_FUEL, PROP_WATER, PROP_MELT, CHEST; RANG (Main.bell_rang); METEOR (Main.meteor_falls); LANTERN_FLEW (Effects.lanterns); BALL (BallView); MELODIES, MUSIC, MUSIC_STOP, MUSIC_NOTE, MUSIC_AT (Main.instruments); PLANS, PLAN_CELLS, GHOST_THING, GHOST_THING_GONE (`game.plans`); PLAN_HISTORY (`game.build`); CLOCK; ANIMAL, ANIMAL_GONE, SNAP, STEP, TAME; PEOPLE, PERSON_GONE (the other
## players, `game.others`); TEAM, INVITES, MATES (`game.team`); CLAIMS, SQUARES, LAND (`game.land`); FIGHT (`game.team`); CHEATS_MAY (`game.link`); HEARD (the chat, `game.hud.chat`, and the line over the
## speaker's head); NOTED (the server's notices to its host, `game.hud.server_note`); MOTD (its message of the day, `game.link`); over a socket the world too:
## CHUNK, FORGET, CELLS, CRACKS, DROPS with the list, TAKEN, into `game.world_maker` (RemoteGen),
## the world and `game.actions`' signals, and SEEN (`game.seen`)), and the client's own event each frame: where
## its body is and what the hands do (INPUT), which the rules on the server act from.
## `game` is the Main node; the copies are `game.character`, `game.workshop`,
## `game.placed`, `game.clock` and `game.wildlife`.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Whales := preload("res://src/shared/game/nature/whales.gd")
const Ice := preload("res://src/shared/game/nature/ice.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const RemoteGen := preload("res://src/client/net/remote_gen.gd")

const CELL := WorldData.CELL

var game
## The last INPUT sent: the next goes only when something changed.
var _last: Array = []
## Whether the skills were told before: the first SKILLS event raises no level.
var _skills_told := false
## World units past the screen's edge an animal still counts as looked at (it moves
## every frame, so one walking in is already on its way; see Wildlife.look_from).
const SEEN_MARGIN := 4.0


func _init(g) -> void:
	game = g


## Listens to connection `net` (Connection): its events, and sends the body before each
## request, so the rules act from where the body is now.
func watch(net) -> void:
	net.event.connect(_on_event)
	net.sending.connect(send_input)


## Gives the copies the events that came before the world was made.
func replay() -> void:
	var events := _pending
	_pending = []
	for e: Array in events:
		_on_event(e[0], e[1])


## The frame's INPUT (send_input) at most once in INPUT_EVERY_MS: a screen faster than
## 60 Hz sends no more of them than the server reads (2026-12-03 audit NET-103). The
## body before a request goes at once (send_input), and so does a frame it jumped in:
## `jumped` holds for that frame alone, and a jump in the air the server is not told of
## it cannot make, so it refused the claims that rose and threw the body back.
func tick_input() -> void:
	var now := Time.get_ticks_msec()
	var p = game.player
	if not input_due(now, _input_at, p.body.jumped):
		return
	_input_at = now
	send_input()


## Whether the frame's INPUT goes at `now` (ms), the last having gone at `last`.
static func input_due(now: int, last: int, jumped: bool) -> bool:
	return jumped or now - last >= INPUT_EVERY_MS


## Milliseconds between two of the frame's INPUT at least (tick_input), and when the last went.
const INPUT_EVERY_MS := 16
var _input_at := -INPUT_EVERY_MS


## Tells the server where the body is and what the hands hold (INPUT) when any of it
## changed since the last time.
func send_input() -> void:
	var p = game.player
	if p == null:
		# Something is asked while the world is still being made (the settings put back to their defaults).
		return
	var c = game.controls
	# The hands are copied: an Array made of the controls' shares their data, so the
	# last input sent would change with them and never differ.
	# The screen: half its size in world units (the tops keep their pixels a cell at any
	# tilt, PixelView.squash 1), along the camera's right and across it.
	var half: Vector2 = Vector2(game.view.image_size) / PixelView.PIXELS_PER_UNIT * 0.5 + Vector2.ONE * SEEN_MARGIN
	var now: Array = [p.position, c.feet(), c.step(), [c.hands[0], c.hands[1]], c.active, c.brush,
		p.body.move_input.length() > 0.1, p.body.swimming, p.body.jumped, p.body.air_jumps, p.body.bumped,
		PixelView.right, half, p.body.on_ground, p.work_kind, p.work_length, p.work_n, p.work_at,
		snappedf(minf(p.body.move_input.length(), 1.0), 0.05)]
	if now == _last:
		return
	_last = now
	game.net.send(Protocol.INPUT, now)


## Whether `v` is a number and not NaN or infinite (a server's word is checked: audit NET-16).
static func _finite(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))


## Who the other players are (Protocol.PERSON) and how they last moved (PEOPLE), by id: the
## two make the whole entry Others takes.
var _persons := {}
var _moves := {}


## Takes who other players are (Protocol.PERSON): the whole entries of those whose moves
## are known (Others.take_people).
func take_persons(list: Array) -> Array:
	var out := []
	for p: Variant in list:
		if p is Array and p.size() == 9 and p[0] is int and p[2] is Dictionary and p[4] is Dictionary and p[5] is Dictionary \
				and p[6] is String and (p[7] is float or p[7] is int) and p[8] is int:
			if p[8] != 0:
				_known_as(p[8], p[0])
			_persons[p[0]] = p
			if _moves.has(p[0]):
				out.append(_entry(_moves[p[0]]))
	return out


## The one told of as number `was` till now, a shape in the dark or music out of it, is player `id`: what is kept of
## them goes on under their own number, so their figure, their melody and a weapon's aim locked on them do too.
func _known_as(was: int, id: int) -> void:
	_persons.erase(was)
	if _moves.has(was):
		_moves[id] = [id] + _moves[was].slice(1)
		_moves.erase(was)
	if game == null:
		return
	game.others.known_as(was, id)
	if game.instruments != null:
		game.instruments.known_as(was, id)
	if game.controls != null:
		game.controls.known_as(was, id)


## Takes how other players move (Protocol.PEOPLE): the whole entries of those known.
func take_moves(list: Array) -> Array:
	var out := []
	for m: Variant in list:
		if m is Array and m.size() == 17 and m[0] is int and m[5] is int and m[15] is int and m[16] is int:
			_moves[m[0]] = m
			if _persons.has(m[0]):
				out.append(_entry(m))
	return out


## The whole entry of a player (as Others.take_people reads it) from their move `m` and
## who they are.
func _entry(m: Array) -> Array:
	var p: Array = _persons[m[0]]
	var flags: int = m[5]
	return [m[0], p[1], m[1], m[2], m[3], m[4], flags & Protocol.MOVING != 0, flags & Protocol.SWIMMING != 0,
		flags & Protocol.ON_GROUND != 0, m[6], m[7], m[8], m[9], p[2], p[3], m[10], m[11], m[12], p[4], p[5],
		flags & Protocol.KITE_UP != 0, str(m[13]), p[6], float(p[7]), flags & Protocol.HELPING != 0,
		flags & Protocol.DRAWING != 0, flags & Protocol.SAFE != 0, flags & Protocol.BITING != 0, m[14], m[15], m[16],
		flags & Protocol.GUARDING != 0, flags & Protocol.ZIPPING != 0]


## Events that came before the world was made (over a socket the server speaks right
## after the welcome), replayed by `replay` once it is.
var _pending: Array = []


func _on_event(kind: String, args: Variant) -> void:
	if kind in [Protocol.MOD_LIST, Protocol.MOD_DATA, Protocol.MODS]:
		# The mods' files are taken by ModFetch and ModReload, not kept here for the copies.
		return
	if game.world == null:
		_pending.append([kind, args])
		return
	match kind:
		Protocol.YOU, Protocol.VITALS, Protocol.EFFECTS, Protocol.SKILLS, Protocol.KNOWLEDGE, Protocol.SHOP, \
				Protocol.SAY, Protocol.MADE, Protocol.ALBUM, Protocol.FINDS, Protocol.TELEPORT, Protocol.KITE_FLOWN, \
				Protocol.LINE, Protocol.FLOW, Protocol.KNOCK, Protocol.PUSH:
			_take_body(kind, args)
		Protocol.RULES, Protocol.CHEATS_MAY, Protocol.MOTD, Protocol.NOTED, Protocol.CLOCK, Protocol.PHENOMENA:
			_take_server(kind, args)
		Protocol.CHUNK, Protocol.FORGET, Protocol.CRACKS, Protocol.CRUMBLED, Protocol.CELLS, Protocol.GRASS, \
				Protocol.SPORES, Protocol.ICE_HOLES, Protocol.DROPS, Protocol.TAKEN, Protocol.SEEN, Protocol.FIRES, \
				Protocol.STRIKE, Protocol.RANG, Protocol.BLOCKED, Protocol.HURT, Protocol.METEOR, Protocol.WHALE, Protocol.BALL, Protocol.SKETCHED, Protocol.LANTERN_FLEW:
			_take_land(kind, args)
		Protocol.PROPS, Protocol.PROP, Protocol.PROP_GONE, Protocol.PROP_LIT, Protocol.PROP_OPENED, \
				Protocol.PROP_FUEL, Protocol.PROP_WATER, Protocol.PROP_MELT, Protocol.CHEST, Protocol.PLANS, \
				Protocol.PLAN_CELLS, Protocol.GHOST_THING, Protocol.GHOST_THING_GONE, Protocol.PLAN_HISTORY, \
				Protocol.VESSELS, Protocol.VESSEL, Protocol.VESSEL_GONE, Protocol.VESSEL_CARGO:
			_take_things(kind, args)
		Protocol.ANIMAL, Protocol.ANIMAL_GONE, Protocol.SNAP, Protocol.STEP, Protocol.TRAIL, Protocol.LIMP, Protocol.TAME, \
				Protocol.PACK, Protocol.MINDS, Protocol.HOWL, Protocol.WARNED, Protocol.SPITTED:
			_take_animals(kind, args)
		Protocol.MELODIES, Protocol.MUSIC, Protocol.MUSIC_STOP, Protocol.MUSIC_NOTE, Protocol.MUSIC_AT:
			_take_music(kind, args)
		Protocol.PERSON, Protocol.PEOPLE, Protocol.PERSON_GONE, Protocol.HEARD, Protocol.TEAM, Protocol.MATES, \
				Protocol.SLEEPERS, Protocol.ROSTER, Protocol.CALLED, Protocol.MAP_PIECE, Protocol.TEAM_MARKS, \
				Protocol.INVITES, Protocol.TRADE, Protocol.DUEL, Protocol.DUEL_OVER, Protocol.CARRY, Protocol.ZIP, Protocol.THANKS, Protocol.STARVING, Protocol.ERRANDS, Protocol.RIDE, Protocol.PLACE_NAMES, Protocol.PLACE_HERE, \
				Protocol.CLAIMS, Protocol.SQUARES, Protocol.LAND, Protocol.FIGHT, Protocol.CREW, \
				Protocol.CREW_SWING:
			_take_people(kind, args)


## The player's own: the body, the bag, the skills, the workshop, what is known, how the body is moved.
func _take_body(kind: String, args: Variant) -> void:
	var who = game.character
	match kind:
		Protocol.YOU:
			if args is Dictionary:
				who.take(args)
		Protocol.VITALS:
			if args is Array:
				who.take_vitals(args)
		Protocol.EFFECTS:
			if args is Array:
				who.take_effects(args)
		Protocol.SKILLS:
			if args is Array and args.size() == 1 and args[0] is Dictionary:
				who.skills.take(args[0], _skills_told)
				_skills_told = true
		Protocol.KNOWLEDGE:
			if args is Array and args.size() == 1 and args[0] is Dictionary:
				game.workshop.take_knowledge(args[0])
		Protocol.SHOP:
			if args is Dictionary:
				game.workshop.take(args)
		Protocol.SAY:
			if args is Array and args.size() == 1:
				who.say(str(args[0]))
		Protocol.MADE:
			if args is Array and args.size() == 1:
				var r := Crafting.get_recipe(str(args[0]))
				if not r.is_empty():
					game.workshop.made.emit(r)
		Protocol.ALBUM:
			if args is Array and args.size() == 4 and args[0] is bool and args[1] is Dictionary and args[2] is int and args[3] is Array:
				who.album.take(args[0], args[1], args[2])
				for c: Variant in args[3]:
					if c is Array and c.size() == 2 and c[0] is String and (c[0] == "" or Cards.has(c[0])) and c[1] is int and c[1] > 0:
						who.album.came.emit(c[0], c[1])
		Protocol.FINDS:
			var knows = game.workshop.knowledge
			for f: Variant in args.slice(0, Protocol.FINDS_MOST) if args is Array else []:
				if f is Array and f.size() == 3 and f[0] is String and Cards.OF.has(f[0]) and f[1] is int and f[1] >= 0 and f[2] is bool:
					knows.find.emit(f[0], f[1], f[2])
		Protocol.TELEPORT:
			if args is Array and args.size() == 1 and args[0] is Vector3 and args[0].is_finite():
				who.teleport(args[0])
		Protocol.KITE_FLOWN:
			if args is Array and args.size() == 1 and args[0] is bool:
				who.kite_up = args[0]
				# The action button's label follows the kite.
				who.state_changed.emit()
		Protocol.LINE:
			if args is Array and args.size() == 3 and args[0] is Vector3 and args[2] is int:
				who.line = args[0]
				who.bite = bool(args[1])
				who.line_float = args[2]
				# The action button and its label follow the line.
				who.state_changed.emit()
		Protocol.FLOW:
			if args is Array and args.size() == 1 and args[0] is Vector2 and args[0].is_finite():
				who.flow = args[0].limit_length(10.0)
		Protocol.KNOCK:
			if args is Array and args.size() == 3 and args[0] is Vector2 and args[0].is_finite() \
					and _finite(args[1]) and _finite(args[2]):
				game.player.knock(args[0], float(args[1]), float(args[2]))
				if game.hud != null:
					game.hud.hurt_from(args[0])
		Protocol.PUSH:
			if args is Array and args.size() == 1 and args[0] is Vector3 and args[0].is_finite():
				var push: Vector3 = args[0]
				game.player.nudge(Vector2(push.x, push.z) / CELL)


## The server's rules and words.
func _take_server(kind: String, args: Variant) -> void:
	match kind:
		Protocol.RULES:
			# Over a socket the server's rules are the game's (in single player they are
			# the same object already); only plain values are taken.
			if args is Array and args.size() == 1 and args[0] is Dictionary and game.host == null:
				var d := {}
				for k: Variant in args[0]:
					var v: Variant = args[0][k]
					if k is String and (v is bool or v is int or v is float or v is String and v.length() < 32):
						d[k] = v
				game.link.take_rules(d)
		Protocol.CHEATS_MAY:
			if args is Array and args.size() == 3 and args[0] is bool and args[1] is String and _finite(args[2]) \
					and game.host == null:
				game.link.take_cheats(args[0], args[1], float(args[2]))
		Protocol.MOTD:
			if args is Array and args.size() == 1 and args[0] is String and game.host == null:
				game.link.take_motd(args[0])
		Protocol.NOTED:
			if args is Array and args.size() == 1 and args[0] is String:
				game.hud.server_note(args[0])
		Protocol.CLOCK:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.clock.from_snapshot(args[0])
				if game.host == null:
					game.settings.take_shared()
		Protocol.PHENOMENA:
			if args is Array and args.size() == 1 and args[0] is Array:
				var calendar = game.clock.calendar
				calendar.take(args[0])


## The world: chunks, cells, what lies and burns on them, what falls and rings. Over a socket it comes into the client's
## own world; over the loop the world is the server's.
func _take_land(kind: String, args: Variant) -> void:
	match kind:
		Protocol.CHUNK:
			if args is Array and args.size() == 3 and args[0] is Vector2i and args[1] is int and args[2] is PackedByteArray \
					and game.host == null:
				# Whole and of no known day until its cracks come after it (Protocol.CRACKS).
				game.world.forget_cracks(args[0])
				if game.world_maker.take_chunk(args[0], args[1], args[2]):
					game.plans.chunk_came(args[0])
				elif not game.ready_to_play:
					# The loading would wait for it for ever. In play the land there is only not drawn.
					game.link.give_up("[the_servers_world_does_not_fit]")
		Protocol.FORGET:
			if args is Array and args.size() == 1 and args[0] is Vector2i and game.host == null:
				game.world_maker.forget(args[0])
				game.chunks.unload_chunk(args[0])
				# What the server tells only with its chunk goes with it: the lights, the blueprint, a fire there.
				game.placed.forget_chunk(args[0])
				game.plans.forget_chunk(args[0])
				game.drawings.forget_chunk(args[0])
				if game.effects != null:
					game.effects.forget_fire(args[0])
		Protocol.SKETCHED:
			if args is Array and args.size() == 2 and args[0] is Vector2i and args[1] is PackedByteArray:
				game.drawings.take(args[0], args[1])
		Protocol.CRACKS:
			if args is Array and args.size() >= 1 and args[0] is Vector2i:
				if args.size() == 3 and args[1] is PackedInt32Array and args[2] is PackedInt32Array and game.host == null:
					game.world.take_cracks(args[0], args[1])
					game.world.take_built(args[0], args[2])
				game.chunks.remesh_chunk(args[0])
		Protocol.CRUMBLED:
			if args is Array and args.size() == 2 and args[0] is Array and args[1] is PackedInt32Array \
					and args[0].size() == args[1].size() and args[0].size() <= 4096 and game.props != null:
				game.props.crumbled(args[0], args[1])
		Protocol.CELLS:
			if args is Array and game.host == null:
				# A felled tree comes as all its cells: each column is drawn again once,
				# from its lowest changed cell, as the server's own world does (ActionsGather.fell).
				# A chunk sent but still to be restored takes its cells after the record
				# (RemoteGen.held), which would lay the old ones over them.
				var cols := {}
				for c in args:
					if c is Array and c.size() == 2 and c[0] is Vector3i and c[1] is int:
						var cell: Vector3i = c[0]
						if game.world_maker.hold_cell(cell, c[1]):
							continue
						if game.world.has_chunk(WorldData.chunk_key(cell.x, cell.z)):
							take_cell(game.world, cell, c[1])
							var col := Vector2i(cell.x, cell.z)
							if not cols.has(col) or cell.y < cols[col].y:
								cols[col] = cell
				for col: Vector2i in cols:
					game.actions.cell_changed.emit(cols[col])
		Protocol.GRASS:
			if args is Array and game.host == null:
				for cell in args:
					if cell is Vector3i and game.world.has_chunk(WorldData.chunk_key(cell.x, cell.z)):
						game.world.set_turf(cell, "")
						game.actions.grass_changed.emit(cell)
		Protocol.SPORES:
			if args is Array and args.size() == 1 and args[0] is Vector3 and args[0].is_finite() and game.host == null:
				game.actions.spores.emit(args[0])
		Protocol.ICE_HOLES:
			# Over a socket the list comes into the client's own world; over the loop the
			# world is the server's.
			if args is Array and args.size() == 1 and args[0] is Array and game.host == null:
				Ice.take_list(game.world, args[0])
			if game.ice_view != null:
				game.ice_view.holes_changed()
		Protocol.DROPS:
			if args is Array and args.size() >= 1 and args[0] is Vector2i:
				# A chunk still to be restored takes them after its record (RemoteGen.held).
				if args.size() == 2 and args[1] is Array and game.host == null \
						and not game.world_maker.hold_drops(args[0], args[1]):
					game.world.drops[args[0]] = args[1]
				game.props.show_drops(args[0])
		Protocol.TAKEN:
			if args is Array and args.size() == 2 and args[0] is String and args[1] is Vector3 and game.host == null:
				game.actions.taken.emit(args[0], args[1])
		Protocol.SEEN:
			if args is Array and args.size() <= 4096 and game.host == null and game.get("seen") != null:
				for key: Variant in args:
					if key is Vector2i:
						game.seen.take_told(key)
		Protocol.FIRES:
			if args is Array and args.size() <= 4096 and game.host == null:
				for f in args:
					if f is Array and f.size() == 2 and f[0] is Vector2i and f[1] is Array \
							and (f[1].is_empty() or f[1].size() == 3 and f[1][0] is int and f[1][1] is int and f[1][2] is bool):
						game.actions.fire_changed.emit(f[0], f[1])
		Protocol.STRIKE:
			if args is Array and args.size() == 1 and args[0] is Vector3 and args[0].is_finite() and game.host == null:
				game.actions.struck.emit(args[0])
		Protocol.RANG:
			if args is Array and args.size() == 4 and args[0] is Vector3 and args[0].is_finite() and args[1] is float \
					and args[1] >= 0.0 and args[1] <= 4096.0 and args[2] is float and args[2] >= 0.0 and args[2] <= 600.0 and args[3] is String:
				game.bell_rang(args[0], args[1], args[2], args[3])
		Protocol.BLOCKED:
			if args is Array and args.size() == 4 and args[0] is int and args[1] is String and args[2] is Vector3 \
					and args[2].is_finite() and args[3] is bool:
				var shield = game.controls.shield
				shield.took(args[0], args[1], args[2], args[3])
		Protocol.HURT:
			if args is Array and args.size() == 5 and args[0] is int and args[1] is Vector3 and args[1].is_finite() \
					and args[2] is int and args[2] > 0 and args[3] is String and args[4] is bool and game.fight_fx != null:
				game.fight_fx.hurt(args[0], args[1], mini(args[2], 1000), args[3], args[4])
		Protocol.METEOR:
			if args is Array and args.size() == 2 and args[0] is Vector3 and args[0].is_finite() and args[1] is bool:
				game.meteor_falls(args[0], args[1])
		Protocol.WHALE:
			var course := Whales.from_record(args)
			if not course.is_empty():
				game.whale_swims(course)
		Protocol.LANTERN_FLEW:
			if args is Array and args.size() == 6 and args[0] is String and args[1] is Vector3 and args[1].is_finite() \
					and args[2] is Vector2 and args[2].is_finite() and args[2].length() < 8.0 and args[3] is int and args[4] is String \
					and args[5] is bool and game.get("effects") != null:
				game.effects.lantern_flies(args)
		Protocol.BALL:
			if args is Array and args.size() == 3 and args[0] is Vector3i and args[1] is Vector3 and args[1].is_finite() \
					and args[2] is Vector2 and args[2].is_finite() and args[2].length() < 256.0 and game.get("props") != null:
				game.props.ball_kicked(args[0], args[1], args[2])


## The things set down, the blueprint, the boats.
func _take_things(kind: String, args: Variant) -> void:
	match kind:
		Protocol.PROPS:
			if args is Array and args.size() == 2 and args[0] is Array and args[1] is bool:
				game.placed.take_props(args[0], args[1])
		Protocol.PROP:
			if args is Array and args.size() == 1 and args[0] is Dictionary:
				game.placed.take_prop(args[0])
		Protocol.PROP_GONE:
			if args is Array and args.size() == 2 and args[0] is Vector3i and args[1] is String:
				game.placed.take_gone(args[0], args[1])
		Protocol.PROP_LIT:
			if args is Array and args.size() == 2 and args[0] is Vector3i:
				game.placed.take_lit(args[0], bool(args[1]))
		Protocol.PROP_OPENED:
			if args is Array and args.size() == 2 and args[0] is Vector3i:
				game.placed.take_open(args[0], bool(args[1]))
		Protocol.PROP_FUEL:
			if args is Array and args.size() in [2, 3] and args[0] is Vector3i and args.slice(1).all(func(n: Variant) -> bool: return n is float or n is int):
				game.placed.take_fuel(args[0], float(args[1]), float(args[2]) if args.size() > 2 else 0.0)
		Protocol.PROP_WATER:
			if args is Array and args.size() == 2 and args[0] is Vector3i and (args[1] is float or args[1] is int):
				game.placed.take_water(args[0], float(args[1]))
		Protocol.PROP_MELT:
			if args is Array and args.size() == 2 and args[0] is Vector3i and (args[1] is float or args[1] is int):
				game.placed.take_melt(args[0], float(args[1]))
		Protocol.CHEST:
			if args is Array and args.size() == 2 and args[0] is Vector3i and args[1] is Dictionary:
				game.placed.take_chest(args[0], args[1])
		Protocol.PLANS:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.plans.take_all(args[0])
		Protocol.PLAN_CELLS:
			if args is Array and args.size() == 3 and args[0] is Array and args[1] is String and args[2] is Array:
				game.plans.take(args[0], args[1], args[2])
		Protocol.GHOST_THING:
			if args is Array and args.size() == 1 and args[0] is Dictionary:
				game.plans.take_thing(args[0])
		Protocol.GHOST_THING_GONE:
			if args is Array and args.size() == 1 and args[0] is Vector3i:
				game.plans.take_thing_gone(args[0])
		Protocol.PLAN_HISTORY:
			if args is Array and args.size() == 2 and args[0] is int and args[1] is int:
				game.build.take_history(args[0], args[1])
		Protocol.VESSELS:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.boats.take_all(args[0])
		Protocol.VESSEL:
			if args is Array:
				game.boats.take(args)
		Protocol.VESSEL_GONE:
			if args is Array and args.size() == 1 and args[0] is int:
				game.boats.take_gone(args[0])
		Protocol.VESSEL_CARGO:
			if args is Array:
				game.boats.take_cargo(args)


## The animals.
func _take_animals(kind: String, args: Variant) -> void:
	match kind:
		Protocol.ANIMAL:
			if args is Array:
				game.wildlife.take_born(args)
		Protocol.ANIMAL_GONE:
			if args is Array:
				game.wildlife.take_gone(args)
		Protocol.SNAP:
			if args is Array:
				game.wildlife.take_snap(args)
		Protocol.STEP:
			if args is Array:
				game.wildlife.take_step(args)
		Protocol.TRAIL:
			if args is Array:
				game.wildlife.take_trail(args)
		Protocol.LIMP:
			if args is Array:
				game.wildlife.take_limp(args)
		Protocol.HOWL:
			if args is Array and args.size() == 3 and args[0] is int and args[1] is Vector3 and args[1].is_finite() and args[2] is bool:
				game.pack_howls(args[0], args[1])
		Protocol.WARNED:
			if args is Array and args.size() == 4 and args[0] is int and args[1] is int and args[2] is String and args[3] is Vector3 and args[3].is_finite():
				game.bird_warns(args[0], args[1], args[2], args[3])
		Protocol.SPITTED:
			if args is Array and args.size() == 2 and args[0] is int and args[1] is Vector3 and args[1].is_finite():
				game.creatures.ran_on_spear(args[0], args[1])
		Protocol.TAME:
			if args is Array:
				game.wildlife.take_tame(args)
		Protocol.PACK:
			if args is Array:
				game.wildlife.take_pack(args)
		Protocol.MINDS:
			if args is Array:
				game.wildlife.take_minds(args)


## The music played near and the player's own melodies.
func _take_music(kind: String, args: Variant) -> void:
	match kind:
		Protocol.MELODIES:
			if args is Array and args.size() == 1 and args[0] is Array and game.instruments != null:
				game.instruments.take_mine(args[0])
		Protocol.MUSIC:
			if args is Array and args.size() == 7 and args[0] is int and args[1] is String and args[2] is Dictionary \
					and args[3] is String and args[4] is float and args[4] >= 0.0 and args[4] < 3600.0 \
					and args[5] is int and args[6] is float and is_finite(args[6]) and game.instruments != null:
				game.instruments.heard(args[0], args[1], args[2], args[3], args[4], args[5], args[6])
		Protocol.MUSIC_STOP:
			if args is Array and args.size() == 1 and args[0] is int and game.instruments != null:
				game.instruments.stopped(args[0])
		Protocol.MUSIC_NOTE:
			if args is Array and args.size() == 4 and args[0] is int and args[1] is String and args[2] is int \
					and args[3] is bool and game.instruments != null:
				game.instruments.live(args[0], args[1], args[2], args[3])
		Protocol.MUSIC_AT:
			if args is Array and args.size() == 2 and args[0] is int and args[1] is Vector3 and args[1].is_finite() \
					and game.instruments != null:
				game.instruments.take_place(args[0], args[1])


## The other players: who and where they are, the team, trade, duels, the land claimed.
func _take_people(kind: String, args: Variant) -> void:
	match kind:
		Protocol.PERSON:
			if args is Array:
				game.others.take_people(take_persons(args))
		Protocol.PEOPLE:
			if args is Array:
				game.others.take_people(take_moves(args))
		Protocol.PERSON_GONE:
			if args is Array and args.size() == 1 and args[0] is int:
				_persons.erase(args[0])
				_moves.erase(args[0])
				game.others.take_gone(args[0])
		Protocol.HEARD:
			if args is Array and args.size() == 4 and args[0] is int and not game.hidden.has(args[0]):
				game.hud.hear(args[0], str(args[1]), str(args[2]), bool(args[3]))
				if not args[3]:
					game.others.speak(args[0], str(args[2]))
		Protocol.TEAM:
			if args is Array and args.size() == 1 and args[0] is Dictionary:
				game.team.take_team(args[0])
		Protocol.MATES:
			if args is Array and args.size() in [1, 2] and args[0] is Array:
				game.team.take_mates(args[0], args[1] if args.size() == 2 and args[1] is Array else [])
		Protocol.SLEEPERS:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.hud.take_sleepers(args[0])
		Protocol.ROSTER:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.team.take_roster(args[0])
		Protocol.CALLED:
			if args is Array and args.size() == 4 and args[0] is int and args[1] is String and args[2] is Vector2i \
					and args[3] is float and args[3] > 0.0 and args[3] <= 600.0 and not game.hidden.has(args[0]):
				game.team.take_call(args[0], args[1], args[2], args[3])
		Protocol.MAP_PIECE:
			if args is Array and args.size() == 3 and args[0] is int and (args[1] is Vector2i or args[1] is Vector3i) \
					and args[2] is PackedByteArray and game.hud != null:
				game.hud.map_piece(args[0], args[1], args[2])
		Protocol.TEAM_MARKS:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.team.take_marks(args[0])
		Protocol.INVITES:
			if args is Array and args.size() in [1, 2, 3] and args[0] is Array:
				game.team.take_invites(args[0], args[1] if args.size() >= 2 and args[1] is Array else [],
					args.size() == 3 and args[2] == true)
		Protocol.TRADE:
			if args is Array and args.size() == 3 and args[0] is Array and args[1] is Array and args[2] is int:
				game.trade.take(args[0], args[1], args[2])
		Protocol.DUEL:
			if args is Array and args.size() == 3 and args[0] is Array and args[1] is Array and args[2] is int:
				game.duel.take(args[0], args[1], args[2])
		Protocol.DUEL_OVER:
			if args is Array and args.size() == 1 and args[0] is String:
				game.duel.take_over(args[0])
				if game.fight_fx != null:
					game.fight_fx.duel_over(args[0])
		Protocol.CARRY:
			if args is Array and args.size() == 4 and args[0] is Array and args[1] is int and args[2] is String and args[3] is int:
				game.carry.take(args[0], args[1], args[2], args[3])
		Protocol.ZIP:
			if args is Array and args.size() == 2 and args[0] is Array and args[1] is Array:
				game.zip.take(args[0], args[1])
		Protocol.THANKS:
			if args is Array and args.size() == 3 and args[0] is Array and args[1] is Array and args[2] is int:
				game.thanks.take(args[0], args[1], args[2])
		Protocol.STARVING:
			if args is Array and args.size() == 1 and args[0] is int:
				game.home_chores.take_starving(args[0])
		Protocol.ERRANDS:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.errands.take(args[0])
		Protocol.PLACE_NAMES:
			if args is Array and args.size() == 2 and args[0] is Array and args[1] is bool:
				game.place_names.take(args[0], args[1])
		Protocol.PLACE_HERE:
			if args is Array and args.size() == 2 and args[0] is Array and args[1] is bool:
				game.place_names.take_here(args[0], args[1])
		Protocol.RIDE:
			if args is Array and args.size() == 6 and args[0] is int and args[1] is String and args[2] is int and args[3] is bool \
					and args[4] is float and args[5] is bool:
				game.horseback.take(args)
		Protocol.CLAIMS:
			if args is Array and args.size() == 1 and args[0] is Array:
				game.land.take_claims(args[0])
		Protocol.SQUARES:
			if args is Array and args.size() == 2 and args[0] is Array:
				game.land.take_squares(args[0], bool(args[1]))
		Protocol.LAND:
			if args is Array and args.size() == 6 and args[5] is Array:
				game.land.take_land(args)
		Protocol.FIGHT:
			if args is Array and args.size() == 4:
				game.team.take_fight(args)
		Protocol.CREW:
			if args is Array and game.crew != null:
				game.crew.take(args)
		Protocol.CREW_SWING:
			if args is Array and game.crew != null:
				game.crew.swing(args)


## Cell `cell` of the copy of the world `w` as the server sent it (`v`: material, form
## << 8). A bed watered or dried keeps its crop: set_cell would forget it, and the
## crop would vanish here until its chunk came again.
static func take_cell(w, cell: Vector3i, v: int) -> void:
	RemoteGen.take_cell(w, cell, v)
