extends RefCounted
## How warm it is where a body stands, and how it feels to that body (plan/design/
## first-hours.md: soft survival, wet freezes faster, fire and a roof warm, winter nights
## are dangerous without fire or warm clothes). The air comes from the column's biome
## (its warmth window), the season, the time of day and the weather; the body feels it
## warmer by a burning campfire, under a roof and in clothes (an item's `warmth`, less
## when wet), colder when wet or swimming. Vitals turns the feel into the body's warmth.
## Shared: the server decides it, the client shows the air on the clock line. Numbers are
## degrees Celsius.

const Biomes := preload("res://src/shared/content/biomes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The air over a biome of warmth 0 and 1 (the middle of its warmth window), at midday
## in spring.
const COLDEST := -10.0
const WARMEST := 35.0
## How the season moves the air (spring, summer, autumn, winter).
const SEASON := [0.0, 8.0, -3.0, -14.0]
## The day's round of the air (see daily): the warmest of a clear day comes at this
## sun time (Clock.sun_time: sunrise 0.25, noon 0.5, sunset 0.75; 0.6 is about three in
## the afternoon in spring), the coldest at sunrise, DAY_SWING degrees below it; clouds
## keep the warmth in at night and the sun off by day, a full sky of them leaves
## CLOUDED_SWING of the swing.
const WARMEST_AT := 0.6
const DAY_SWING := 11.0
const CLOUDED_SWING := 0.4
## How much colder rain, snow and wind make the air felt under the open sky (per their
## strength in Clock.WEATHERS).
const RAIN_CHILL := 4.0
const SNOW_CHILL := 5.0
const WIND_CHILL := 2.0
## ...and how much colder the hail lying on the ground (Clock.hail_on), till it has melted.
const HAIL_CHILL := 2.0
## A burning campfire warms this much at its middle, down to nothing FIRE_REACH world
## units off; a fire low on fuel warms less (FIRE_LOW of it about to go out).
const FIRE_HEAT := 26.0
const FIRE_REACH := 3.5
const FIRE_LOW := 0.4
## A stove whose stone took the heat of its fire in (an item's `fire.keeps_heat`) goes on warming after it is out, this share of
## a full fire's warmth as its stone is about to be cold and still hot (Placed.stone_warmth).
const STONE_HEAT := Vector2(0.15, 0.6)
## A lamp that warms (an item's `heats`) does so within this many world units (lamp_heat): enough for a tent beside it.
const LAMP_REACH := 2.5
## A roof overhead keeps rain, snow and wind off and holds this much warmth.
const ROOF := 3.0
## A room shut in all round (Rooms) holds this much more, with no fire in it.
const ROOM_SHUT := 3.0
## A warm room (warm_room): under a roof that goes on ROOM_RING cells round the body
## (ROOM_ROOFED of the eight cells that far roofed too, as a room's are, not a porch's
## eaves) with a burning fire under a roof within ROOM_REACH world units (a hearth, a
## stove). The client's look of it: no breath steams, no prints stay on the floor.
const ROOM_RING := 2
const ROOM_ROOFED := 6
const ROOM_REACH := 6.0
const RING: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
## Wet clothes and skin: this much colder at full wetness, and clothes keep only
## WET_CLOTHES of their warmth then.
const WET_CHILL := 8.0
const WET_CLOTHES := 0.5
## The shade of a hat worn (an item's `sun_guard` degrees) under a sky full of clouds
## keeps only this share of its help; at night it helps nothing.
const SHADE_CLOUDED := 0.4
## Water is this much colder than the air (and never warmer than WATER_MOST).
const WATER_CHILL := 6.0
const WATER_MOST := 22.0
## Water with ice on it (WorldCells.icy) feels no warmer than this to a body in it.
const ICE_WATER := -15.0


## The berries after the frost (backlog 2д.4, Warmth.frosty): the mornings are frosty where the air at a clear dawn
## of the season (the biome's and the season's, DAY_SWING under the day's warmest) is below FROST degrees, in winter
## and from FROST_AUTUMN of autumn on (the cold biomes' first frosts).
const FROST := 0.0
const FROST_AUTUMN := 0.5
## Clock's autumn and winter (its SEASON_IDS).
const AUTUMN := 2
const WINTER := 3


## How many degrees colder it is while the moon covers the sun whole (Clock.eclipse).
const ECLIPSE_CHILL := 9.0


## The air at world point `p` (world units), by its column's biome in `world`, the
## season, the hour (daily) and the weather of `clock`, under the open sky; `roofed`
## keeps the weather off. The air the playtest page pins (Clock.air_pin) takes the place
## of the biome's and the season's, the same everywhere; the night and the weather still
## cool it.
static func air(world, clock, p: Vector3, roofed := false) -> float:
	var t := 0.5
	var b: int = WorldData.NO_BIOME
	if world != null:
		b = world.biome_at(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))
	if world != null and (clock == null or not clock.air_pinned()):
		if b >= 0 and b < Biomes.RECORDS.size():
			var w: Array = Biomes.RECORDS[b].warmth
			t = (w[0] + w[1]) * 0.5
	var out := lerpf(COLDEST, WARMEST, t)
	if clock != null:
		if clock.air_pinned():
			out = clock.air_pin
		else:
			out += SEASON[clampi(clock.season, 0, 3)]
		out -= daily(clock) + ECLIPSE_CHILL * (1.0 - clock.eclipse_left())
		if not roofed:
			var w: Dictionary = clock.felt_at(world, p) if world != null else clock.felt(b)
			out -= RAIN_CHILL * w.get("rain", 0.0) + SNOW_CHILL * w.get("snow", 0.0) + WIND_CHILL * w.get("wind", 0.0) + HAIL_CHILL * clock.hail_on(b)
	return out


## Whether the mornings are frosty at world point `p` now (FROST): what the frost has touched there is sweeter
## (an item's `frosted`). By the biome and the season alone, not the weather of the day: the same all the day long;
## the air the playtest page pins takes the biome's and the season's place.
static func frosty(world, clock, p: Vector3) -> bool:
	if clock == null or not (clock.season == WINTER or (clock.season == AUTUMN and clock.season_part() >= FROST_AUTUMN)):
		return false
	var base: float
	if clock.air_pinned():
		base = clock.air_pin
	else:
		var t := 0.5
		var b: int = world.biome_at(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL)) if world != null \
			else WorldData.NO_BIOME
		if b >= 0 and b < Biomes.RECORDS.size():
			var w: Array = Biomes.RECORDS[b].warmth
			t = (w[0] + w[1]) * 0.5
		base = lerpf(COLDEST, WARMEST, t) + SEASON[clampi(clock.season, 0, 3)]
	return base - DAY_SWING < FROST


## How many degrees colder than the warmest of the day the air is now, by `clock`'s
## sun time and clouds: it warms from sunrise till WARMEST_AT and cools slowly through
## the evening and the night down to the next sunrise.
static func daily(clock) -> float:
	var s: float = clock.sun_time()
	var w: float
	var rise := 0.25
	if s >= rise and s < WARMEST_AT:
		w = 0.5 - 0.5 * cos(PI * (s - rise) / (WARMEST_AT - rise))
	else:
		w = 0.5 + 0.5 * cos(PI * fposmod(s - WARMEST_AT, 1.0) / (1.0 - WARMEST_AT + rise))
	var swing := DAY_SWING * lerpf(1.0, CLOUDED_SWING, clampf(clock.clouds, 0.0, 1.0))
	return swing * (1.0 - w)


## The warmth of the burning campfires of `placed`, and of the stoves still warm, near world point `p`: the most any one
## gives (see FIRE_HEAT, strength).
static func fire_heat(placed, p: Vector3) -> float:
	if placed == null:
		return 0.0
	var best := 0.0
	for e: Dictionary in placed.fires:
		var strong := strength(placed, e)
		if strong <= 0.0:
			continue
		var d: float = placed.center(e).distance_to(p)
		if d < FIRE_REACH:
			best = maxf(best, FIRE_HEAT * strong * (1.0 - d / FIRE_REACH))
	return best


## How strongly fire `e` of `placed` warms, 0..1: a burning one by the fuel it has left (FIRE_LOW), one gone out by what
## its stone still holds (STONE_HEAT), nothing for any other.
static func strength(placed, e: Dictionary) -> float:
	if e.lit:
		return lerpf(FIRE_LOW, 1.0, placed.fuel_share(e))
	var stone: float = placed.stone_warmth(e)
	return lerpf(STONE_HEAT.x, STONE_HEAT.y, stone) if stone > 0.0 else 0.0


## The warmth near world point `p` of the lamps set down that warm a little (Placed.heaters: an item's `heats` degrees at
## its flame, nothing LAMP_REACH off): the most any one gives. A lamp is no fireside: nobody rests by it as by a fire
## (Character._warm).
static func lamp_heat(placed, p: Vector3) -> float:
	if placed == null:
		return 0.0
	var best := 0.0
	for e: Dictionary in placed.heaters:
		var d: float = placed.center(e).distance_to(p)
		if d < LAMP_REACH:
			best = maxf(best, Items.get_item(e.item).heats * (1.0 - d / LAMP_REACH))
	return best


## Whether a light set down that smells (an item's `scents`, cells) burns by world point `p` (Placed.scents).
static func scented(placed, p: Vector3) -> bool:
	return placed != null and placed.scents.any(func(e: Dictionary) -> bool:
		return e.get("lit", false) and placed.center(e).distance_to(p) <= Items.get_item(e.item).scents * WorldData.CELL)


## The degrees shut room `room` (Rooms.Room, null for none) adds to the feel `feel_t` of a body under its roof that a fire
## beside it warms by `fire`: what any shut room holds and what its fires warmed it over that. It only takes the cold
## away, never past Vitals.COMFY_HIGH: people air a room too warm. None with a door open but what is still held.
static func room_gain(room, fire: float, feel_t: float) -> float:
	if room == null:
		return 0.0
	var gain: float = (ROOM_SHUT if room.shut else 0.0) + maxf(0.0, room.heat - fire)
	return clampf(Vitals.COMFY_HIGH - feel_t, 0.0, gain)


## Whether world point `p` (a body's feet) is in a warm room (ROOM_REACH): under a roof
## over the head that goes on round it, with a burning fire (or a stove still warm) of `placed` under a roof near.
static func warm_room(world, placed, p: Vector3) -> bool:
	if world == null or placed == null:
		return false
	var x := floori(p.x / WorldData.CELL)
	var y := floori(p.y / WorldData.CELL + 0.01)
	var z := floori(p.z / WorldData.CELL)
	if world.roof_level(x, z) <= y + 1:
		return false
	var n := 0
	for i in RING.size():
		var d: Vector2i = RING[i] * ROOM_RING
		if world.roof_level(x + d.x, z + d.y) > y:
			n += 1
		elif i + 1 - n > RING.size() - ROOM_ROOFED:
			return false
	if n < ROOM_ROOFED:
		return false
	for e: Dictionary in placed.fires:
		if strength(placed, e) <= 0.0:
			continue
		var at: Vector3 = placed.center(e)
		if at.distance_squared_to(p) > ROOM_REACH * ROOM_REACH:
			continue
		if world.roof_level(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL)) > floori(at.y / WorldData.CELL):
			return true
	return false


## The warmth of the clothes worn (Inventory.gear, each item's `warmth`), by their
## quality (`quality`: body slot -> its quality, Quality.lasts; normal for one not in it).
static func clothes(gear: Dictionary, quality := {}) -> float:
	var out := 0.0
	for on: String in gear:
		var q: int = quality.get(on, Items.NORMAL_QUALITY)
		out += Items.get_item(gear[on]).get("warmth", 0.0) * Quality.lasts(q)
	return out


## The feel `feel_t` under the shade of a hat worn that takes off `guard` degrees of the
## sun's heat (the best `sun_guard` worn), under the open sky by `clock`'s daylight and
## clouds: only heat is taken off, never below Vitals.COMFY_HIGH, and nothing at night.
static func sun_shade(clock, guard: float, feel_t: float) -> float:
	if clock == null or guard <= 0.0 or feel_t <= Vitals.COMFY_HIGH:
		return feel_t
	var sun: float = clock.daylight() * lerpf(1.0, SHADE_CLOUDED, clampf(clock.clouds, 0.0, 1.0))
	return maxf(Vitals.COMFY_HIGH, feel_t - guard * sun)


## How warm it feels to a body in air `air`, by fires giving `fire`, in clothes of
## warmth `worn`, wet by `wet` (0..1), under a roof or not, swimming or not.
static func feel(air_t: float, fire: float, worn: float, wet: float, roofed: bool, swimming: bool) -> float:
	var out := air_t
	if swimming:
		return minf(air_t - WATER_CHILL, WATER_MOST)
	out += fire + worn * lerpf(1.0, WET_CLOTHES, wet) - WET_CHILL * wet
	if roofed:
		out += ROOF
	return out
