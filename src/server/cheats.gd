extends RefCounted
## The switches of «Тестирование» on a server: the game of a player who may cheat there
## (Config.cheats, Server.may_cheat) sends those changed (Protocol.CHEATS, Requests.may_cheat,
## src/client/ui/settings/settings_apply.gd `send_cheats`); the game in one's own world sends them the
## same way to its server in the game (LocalHost), so this is the one place they take
## effect. Their own (OWN; `put_back` once they may cheat no more): the pace of walking and work, jumps in the
## air, the walk through everything («noclip», Body.noclip), the rate of skills, overload, endless resources (Inventory.endless: what is spent stays in the bag), hunger, thirst, illness, fatigue, cold, fall damage, harm
## (invulnerability). The world's, for
## everyone on it: free building (turned on, the one asking gets a block of each kind
## their bag lacks, to take in the hand), tool wear, instant crafting, free items, animal
## attacks, the pace of building decay, and on the clock the season, a rare phenomenon, the weather, the moon, the air's warmth, the hour and the
## pace of time; once, a teleport of the body to a point («at»: a marker or a respawn point
## of the page, the place one died at), a gentle death («slow_death»), the weather's
## strengths and what it left on the ground put back («weather_state», Clock.set_state),
## the weather settled at once («weather_now», the benchmark) and the benchmark's forest fire
## round the one asking, held as it burns, or every fire put out («wildfire»); all of the
## world's back as the server has them («world_back», `put_world_back`: «По умолчанию» on a
## server, and once nobody may cheat there). Every value is
## checked for its type and clamped; a key not known is left.

## Bounds of the numbers (the page offers at most 8, 200 and 100).
const MOST_SPEED := 8.0
const MOST_SKILL := 200.0
const MOST_BOOST := 100.0
## The air the page may pin, degrees each way («air_temp»; colder than this frees it).
const MOST_AIR := 60.0
## The strongest wind the page may pin («wind»; a blizzard is 2.5), and any angle («wind_dir»).
const MOST_WIND := 3.0
## The quickest stage of building decay the page may set, game days («decay_days»; 0
## gives the server's own back).
const LEAST_DECAY_DAYS := 0.01
const MOST_DECAY_DAYS := 1000.0
## The farthest from the world's middle a teleport («at») goes, in world units on each axis.
const MOST_FAR := 1.0e6
## The benchmark's forest fire («wildfire», Wildfire.light_round): this many of the trees
## nearest the one asking alight, the grass round them, within FIRE_REACH cells (a fire at
## its most: Wildfire.MOST_BURNING columns, more trees than a client draws flames for; the
## benchmark's pine wood has 3 trees within 12 cells of its forest place, 2026-12-13).
const FIRE_TREES := 10
const FIRE_REACH := 16
## The test page's fire («wildfire»: "near"): so many cells off the one asking, in a round this wide each way.
const FIRE_OFF := 13
const FIRE_ROUND := 8
## With this many trees to the north no other side is looked at.
const FIRE_ENOUGH := 3
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Rules := preload("res://src/shared/game/rules.gd")

## Switches of the character (vitals and the bag) and of the world's rules.
const VITALS := ["hunger", "thirst", "illnesses", "fatigue", "cold", "falls", "harm"]
const RULES := ["free_build", "tool_wear", "instant_craft", "free_items", "animal_attacks"]
## The player's own switches as the game comes.
const OWN := {"speed": 1.0, "air": false, "noclip": false, "skill": 1.0, "heavy": true, "endless": false,
	"hunger": true, "thirst": true, "illnesses": true, "fatigue": true, "cold": true, "falls": true, "harm": true}


## Takes the switches in `d` for player `who` in `session` (the pace of time `boost`
## times the server's own, `day_speed`; `own_rules` the server's own rules, Config.rules);
## false when `d` is no Dictionary.
static func apply(session, who, d: Variant, day_speed := 1.0, own_rules := {}) -> bool:
	if not d is Dictionary:
		return false
	_take_own(who, d)
	if d.get("world_back") is bool and d.world_back:
		put_world_back(session, own_rules, day_speed)
	_take_worlds(session, who, d, day_speed, own_rules)
	return true


## The player's own switches back as the game comes: one who may cheat no more, or came back to
## a character that kept them (Server).
static func put_back(who) -> void:
	_take_own(who, OWN)


## The world's switches back as the server has them: its rules (`own_rules`, Config.rules), the pace
## of its clock and its own air, wind, moon and weather (the real one stays, Clock.real_wind), no rare phenomenon held.
static func put_world_back(session, own_rules: Dictionary, day_speed: float) -> void:
	var own = Rules.of(own_rules)
	for k: String in RULES + ["building_decay_days"]:
		session.rules.set(k, own.get(k))
	var clock = session.clock
	clock.time_speed = day_speed
	clock.moon_pin = -1.0
	clock.air_pin = clock.FREE_AIR
	clock.wind_pin = -1.0
	clock.wind_dir_pin = clock.FREE_WIND_DIR
	clock.calendar.pin = ""
	clock.eclipse_pin = -1.0
	session.eclipses.put_off()
	if clock.real_wind < 0.0:
		clock.weather_auto = true


## The player's own switches of `d` (the keys of OWN).
static func _take_own(who, d: Dictionary) -> void:
	var speed := _number(d, "speed", 1.0, MOST_SPEED)
	if is_finite(speed):
		who.haste = speed
		who.body.speed_scale = speed
	if d.get("air") is bool:
		who.cheat_air = d.air
	if d.get("noclip") is bool:
		who.body.noclip = d.noclip
	var skill := _number(d, "skill", 0.0, MOST_SKILL)
	if is_finite(skill):
		who.skills.rate = skill
	if d.get("heavy") is bool:
		who.inventory.heavy = d.heavy
	if d.get("endless") is bool:
		who.inventory.endless = d.endless
	for k: String in VITALS:
		if d.get(k) is bool:
			who.vitals.set(k, d[k])


## The world's switches of `d` (see apply).
static func _take_worlds(session, who, d: Dictionary, day_speed: float, own_rules: Dictionary) -> void:
	var built_free: bool = session.rules.free_build
	for k: String in RULES:
		if d.get(k) is bool:
			session.rules.set(k, d[k])
	if session.rules.free_build and not built_free:
		_give_blocks(who)
	var decay_days := _number(d, "decay_days", 0.0, MOST_DECAY_DAYS)
	if is_finite(decay_days):
		session.rules.building_decay_days = maxf(decay_days, LEAST_DECAY_DAYS) if decay_days > 0.0 \
			else float(Rules.of(own_rules).building_decay_days)
	var clock = session.clock
	var boost := _number(d, "boost", 0.0, MOST_BOOST)
	if is_finite(boost):
		clock.time_speed = day_speed * boost
	var season := _number(d, "season", 0.0, 3.0)
	if is_finite(season):
		clock.set_season(int(season))
	# A rare phenomenon held at its height whatever the season ("" lets the calendar go on by itself).
	# One that falls from the sky cannot be held: it comes now, before the eyes of the one asking where their land allows it. No more
	# can an eclipse: it begins now, by day under a clear sky.
	if d.get("phenomenon") is String and (d.phenomenon == "" or Phenomena.BY_ID.has(d.phenomenon)):
		session.eclipses.put_off()
		if Phenomena.darkens(Phenomena.get_record(d.phenomenon)):
			session.eclipses.call_up(d.phenomenon)
		elif Phenomena.falls(Phenomena.get_record(d.phenomenon)):
			session.meteorites.look_for(d.phenomenon, who, true)
		else:
			clock.calendar.pin = d.phenomenon
	# A whale comes to the one asking (Whales), if they sit in a boat out on the deep sea: any (true) or of the kind named.
	var whale: Variant = d.get("whale")
	if whale is bool and whale or whale is String and whale in session.whales.KINDS:
		if not session.whales.meeting.is_empty():
			who.say("[a_whale_is_about_already]")
		elif session.whales.out_at_sea(who):
			session.whales.begin(who, whale if whale is String else "")
		else:
			who.say("[whales_come_to_a_boat_at_deep_sea]")
	var weather := _number(d, "weather", -1.0, clock.WEATHERS.size() - 1.0)
	if is_finite(weather):
		if weather < 0.0:
			clock.weather_auto = true
		else:
			clock.set_weather(int(weather))
	# What the weather left and its strengths put back, then the weather settled at once (the
	# benchmark: a weather timed as it is, undone after).
	if d.get("weather_state") is Dictionary:
		clock.set_state(d.weather_state)
	if d.get("weather_now") is bool and d.weather_now:
		clock.settle_weather()
	# The benchmark's forest fire: set round the one asking and held as it burns, or put out
	# with nothing burnt (its case undone).
	# "near": a smaller one of the test page a little way off, which burns nobody where they stand.
	if d.get("wildfire") is String and d.wildfire == "near" and not who.is_dead():
		_light_near(session.wildfire, who)
	elif d.get("wildfire") is bool:
		var fire = session.wildfire
		if not d.wildfire:
			fire.put_out()
		elif not who.is_dead():
			var p: Vector3 = who.position
			fire.light_round(Vector2i(floori(p.x / fire.CELL), floori(p.z / fire.CELL)), FIRE_TREES, FIRE_REACH)
			fire.hold()
	var moon := _number(d, "moon", -1.0, 1.0)
	if is_finite(moon):
		clock.moon_pin = moon if moon >= 0.0 else -1.0
	# The sun held covered so far (the benchmark).
	var covered := _number(d, "eclipse", -1.0, 1.0)
	if is_finite(covered):
		clock.eclipse_pin = covered if covered >= 0.0 else -1.0
	var air_t := _number(d, "air_temp", clock.FREE_AIR, MOST_AIR)
	if is_finite(air_t):
		clock.air_pin = air_t if air_t >= -MOST_AIR else clock.FREE_AIR
	var wind_s := _number(d, "wind", -1.0, MOST_WIND)
	if is_finite(wind_s):
		clock.wind_pin = wind_s if wind_s >= 0.0 else -1.0
	var wind_d := _number(d, "wind_dir", clock.FREE_WIND_DIR, PI)
	if is_finite(wind_d):
		clock.wind_dir_pin = wind_d if wind_d >= -PI else clock.FREE_WIND_DIR
	var hour := _number(d, "hour", 0.0, 24.0)
	if is_finite(hour):
		clock.time_of_day = fposmod(hour / 24.0, 1.0)
	if d.get("slow_death") is bool and d.slow_death and not who.is_dead():
		who.vitals.slow_death()
	var at: Variant = d.get("at")
	if at is Vector3 and at.is_finite() and not who.is_dead():
		who.teleport(at.clamp(-Vector3.ONE * MOST_FAR, Vector3.ONE * MOST_FAR))


## A forest fire FIRE_OFF cells from `who`, to the north, where it is seen best, or on the side with more trees; held as it
## burns. Says so when nothing catches there.
static func _light_near(fire, who) -> void:
	fire.put_out()
	var at := Vector2i(floori(who.position.x / fire.CELL), floori(who.position.z / fire.CELL))
	var sides := []
	for way: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		var col := at + way * FIRE_OFF
		sides.append([mini(fire.standing_round(col, FIRE_ROUND), FIRE_ENOUGH), -sides.size(), col])
	sides.sort()
	sides.reverse()
	if fire.clock.rain < fire.RAIN_STOPS:
		for s: Array in sides:
			if fire.light_round(s[2], FIRE_TREES, FIRE_ROUND) > 0:
				fire.hold()
				return
	who.say("[nothing_here_to_burn]")


## One of each block whose kind `who`'s bag lacks (free building takes a block in the hand
## from the bag, without spending it).
## Puts the playtest kit (Items.best_kit: the best tool of each class, a light, the
## biggest bag) into the bag of `who`, each thing the bag and the body lack, and puts the
## bag on when nothing is worn on the back yet (Protocol.KIT, «Выдать инструменты»).
static func give_kit(who) -> void:
	var inv = who.inventory
	for id in Items.best_kit():
		if inv.count(id) > 0 or inv.gear.values().has(id):
			continue
		if who.give(id, 1) < 1:
			break
		var on := Items.wear_on(id)
		if on != "" and inv.gear.get(on, "") == "":
			for i in inv.slots.size():
				if inv.slots[i] != null and inv.slots[i][0] == id:
					who.wear(i)
					break


## Puts every collectible card (Cards) into the album of `who` in each grade it lacks, sketches enough for the next one,
## to look at them all and try putting one together (Protocol.ALBUM_KIT, «Выдать все карточки»).
static func give_cards(who) -> void:
	for r: Dictionary in Cards.ALL:
		for g in Cards.GRADES.size():
			for i in (Cards.SAME if g == 0 else 1) - who.album.count(r.id, g):
				who.album.put_in(r.id, g, int(who.clock.now()))


static func _give_blocks(who) -> void:
	for m in Mat.PLACEABLE:
		var id: String = Items.placed_by[m]
		if id != "" and who.inventory.count(id) == 0:
			who.give(id, 1)


## `d[key]` clamped to `low`..`high`, INF when it is not there or not a finite number.
static func _number(d: Dictionary, key: String, low: float, high: float) -> float:
	var v: Variant = d.get(key)
	if not (v is float or v is int) or not is_finite(float(v)):
		return INF
	return clampf(float(v), low, high)
