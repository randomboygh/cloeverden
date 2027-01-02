extends RefCounted
## The character, part 1 (see character.gd): the limits, the state kept, the bag's and the
## skills' signals, what the owner fills in (_where, say, _came_back), nagging, the start's
## bag, the place to come back to, this life's statistics (note) and laying a thing down.


const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Items := preload("res://src/shared/content/items.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Eaves := preload("res://src/shared/world/eaves.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Ashfall := preload("res://src/shared/game/nature/ashfall.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Finds := preload("res://src/shared/game/player/finds.gd")
const Album := preload("res://src/shared/game/player/album.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const LooksLife := preload("res://src/shared/game/player/looks_life.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")

const CELL := WorldData.CELL
## A message for the same reason is not repeated sooner than this, in seconds.
const NAG_INTERVAL := 3.0
## Health after coming back from death, as a share of full.
const REVIVE_HEALTH := 0.5
## How many fires of the character and their team are offered to come back at.
const RESPAWNS_MAX := 4
## How much faster sleep rests under a roof (see sleep_rate).
const ROOF_SLEEP := 1.5
## Asleep inside a fairy ring (Grass.fairy_ring) sleep rests this much faster, and the
## sleeper dreams: visions (Vitals) of at least RING_DREAMS seconds are left on waking.
const RING_SLEEP := 1.25
const RING_DREAMS := 45.0
## How far (cells) a bed may stand for the sleep button to take the body to it.
const BED_REACH := 8.0
## Actions counted in this life's statistics when paid for, by the name they count as.
const COUNTED := {"dig": "dug", "place": "built"}
## A step longer than this (world units) is a jump of the body to another place, not
## a walk.
const STRIDE_MAX := 3.0
## A body that moved less than this (world units) since the last update stands still: a seat
## by it rests it (Placed.seat_near).
const STILL := 0.01
## A burning campfire touched throws the body back at this speed (cells a second) with
## this hop, and burns again no sooner than BURN_PAUSE seconds after.
const BURN_KNOCK := 6.0
const BURN_HOP := 4.0
const BURN_PAUSE := 0.4
## A plant that pricks (its `pricks`: a cactus) touched within this many cells of the
## body pricks it, throws it back by this much and this hop, and pricks again no sooner
## than PRICK_PAUSE seconds after.
const PRICK_REACH := 0.08
const PRICK_KNOCK := 3.0
const PRICK_HOP := 2.0
const PRICK_PAUSE := 0.8
## What the body's spot touches (a seat, a fire, hot ground, a pricking plant) is asked of
## the world when the body enters another cell, when a step stopped short of something
## (Body.bumped), and otherwise every this many seconds: the same spot gives the same answer.
const SPOT_EVERY := 0.1
## The warmth (air, fires, clothes, roof) and the food in the bag are worked out every
## this many seconds of play, with the days gone since: they change slowly, and each
## asks about the fires, the roof and every thing in the bag (a few ms a frame in a
## phone's browser).
const WARM_EVERY := 0.5
## Stalking (plan/design/creatures-ai.md, scenario 3, the user's pick 2026-12-02): a
## step at no more than QUIET_PACE of the pace the stick can ask for, or standing, is
## quiet, and the wary beasts notice the character nearer (Wildlife.notice). The pace is
## followed over QUIET_SETTLE seconds, so a stop between strides or a jolt of the stick
## does not change it at once.
const QUIET_PACE := 0.5
const QUIET_SETTLE := 0.4

signal state_changed
## Health is gone, before the bag is emptied into the sack (Character.die): what is the
## character's elsewhere (the craft queue's materials, Workshop) comes back into the bag. Not
## told where a death takes nothing (Rules.death_loss).
signal dying

## The world the character lives in, its clock (Clock), its body (Body) and the
## things placed in it (Placed: its fires burn), set by the owner as they come.
var world
var clock
var body
var placed
## The rooms of the session (Rooms), null for one outside it (a client's copy).
var rooms
## The forest fire (Wildfire) whose flames burn the body standing in them; null where the
## world's rules do not run (a client's copy).
var wildfire
## The rules of play (Rules: what a death takes), set by the session; null where they do not run.
var rules
var inventory := Inventory.new()
var vitals := Vitals.new()
## What the character has learned by doing (SkillSet), kept with the player.
var skills := SkillSet.new()
## How much is left until each thing found now and then comes (Finds): kept in the player's record, apart from the
## state told the client.
var finds := Finds.new()
## The album of collectible cards (Album): the parts got for what the character does, the cards put together of them.
var album := Album.new()
## Playtest multiplier of the pace of work («Скорость игрока», as Body.speed_scale is of
## walking): swings, crafts and the like take 1/haste of their time.
var haste := 1.0
## How many times faster the job at a station goes with the others helping at it (Crews;
## the server's, told to the client with Protocol.CREW). Not saved.
var crew_pace := 1.0
## The screen of the character's player, as their client told it (zero: not told):
## half its width and height in world units, the width along `view_right` over the
## ground (the way the camera is turned), the height across it. The animals someone
## looks at are those on a screen (Wildlife.look_from).
var view_half := Vector2.ZERO
var view_right := Vector2(1.0, 0.0)
## Where the character comes back after death, in world units: beside the campfire
## (the spawn's, until fires are made), else where they first stood.
var home := Vector3.ZERO
## The other places to come back at, best first, as find_respawns found them on the
## server (the client's copy is told them with the state): [[title, position]…].
var respawns: Array = []
## Where the character is about to go, in world units (a respawn point picked on the
## death screen, a place of the test page's): the world is made there too (Session.zones),
## so the jump lands in a world built; INF for none. Set by Protocol.PREPARE, dropped on
## arriving (revive, a teleport) or Session.GOING_MS after it was asked for (going_ms, Time).
var going := Vector3.INF
var going_ms := 0
## The character's death while they lie dead, else empty: "cause" (Vitals.hurt_by),
## "day" and "time" (the clock), "at" (where they fell, world units), "sack" (where
## the sack lies, or null), "lost" ([id, count] of each stack the sack holds, what was worn first),
## "loss" (what it took, Rules.death_loss), "worn" ({"gear", "dyes"}: what they lie in, once it went into
## the sack too), "life" (what that life did, see `life`, with "days" lived), "deaths" and "best" (see below).
var death := {}
## What this life has done, by name: "walked" (world units), "dug", "built", "trees",
## "got" (things taken into the bag), "eaten", "crafted", "jumps".
var life := {}
## Points already drawn with the piece of each ink begun, by its item (Drawings).
var inks := {}
## When this life began, in game days (Clock day plus time of day); -1 for a character of a
## save without it before their first frame.
var born := -1.0
## Deaths in this world and the longest life before one, in game days.
var deaths := 0
var best_days := 0.0
## Where the character last fell, in world units; INF before the first death.
var fell_at := Vector3.INF
var _last_at := Vector3.INF
## The share of the walking pace the stick asks for (0 standing, 1 full), followed
## over QUIET_SETTLE seconds (see quiet). On the server it is what the client tells,
## checked over a socket against how the body went (Player.asked_pace).
var pace := 1.0
## When the hands last struck, dug or set something down (Time.get_ticks_msec, act): a beast asleep in its home hears it
## (WildlifeHomes).
var worked_at := -1000000
## Where things were thrown away: those are not taken by themselves until the
## character has walked off (see WorldActions.pick_up_near).
var held_back: Array[Vector3] = []
## Whether they were told of a thing by their feet too heavy for the bag (WorldActions.pick_up_near), till none lies near.
var heavy_told := false
## Where the sacks of this character's deaths lie, in world units, until they are
## taken back whole: the maps mark them.
var sacks: Array[Vector3] = []
## Where the float of the character's fishing line lies on the water, in world units,
## INF while none is cast; `bite` while a fish bites at it; which float it is, the rod's own
## (1..Fishing.FLOATS). Fishing sets them on the server; the client's copy is told them, Protocol.LINE.
var line := Vector3.INF
var bite := false
var line_float := 1
## The vessel the character sits in afloat (Vessels): its item (one with `vessel`) and
## id ("" and 0 on foot), and the seat (0 rows it, 1 is carried). Kept in the save.
var riding := ""
## Where it was when last looked at for the spiders' webs it walks through (WorldActions.brush_webs), INF before.
var webs_from := Vector3.INF
## The gesture being made (Gestures.LIST name, "" none) and until when (seconds, Gestures.make).
var gesture := ""
var gesture_until := 0.0
## Till when (the server's seconds) the whistle that called the animals last goes on (ActionsTame.whistle), or the bird call
## that called a flock (WildlifeFlight.blow_bird_call).
var whistling_until := 0.0
## Why the player does not look at the game ("" looks; Presence.STATES) and since when (the
## server's seconds); not kept in the save.
var presence := ""
var presence_at := 0.0
## Since when (Time.get_ticks_msec seconds, on the server) the weapon that shoots is drawn (ActionsFight.draw):
## INF when it is not; -INF drawn to the full (tests). Not kept in the save.
var draw_from := INF
## The shield held up before the body (Guards.raise), "" none, and since when (Time.get_ticks_msec seconds); the client's
## copy has what its player holds up. Not kept in the save.
var guard := ""
var dashed_at := -INF
var guard_from := 0.0
## Whether the kite in the hand in use is launched (Kites; reeled in once it leaves the hand).
var kite_up := false
## The player's melodies (Music, up to Melody.MOST_MELODIES, Melody.clean each): kept in
## the player's record (Music.to_saved, apart from the state told the client), the
## bundles' presets (Music.presets) for a new character; `melodies_given` once it had them
## (a player who deleted them all keeps none).
var melodies: Array = []
var melodies_given := false
## The outfits remembered (Outfits): a list replaced whole, never changed in place.
var outfits: Array = []
## How much faster stamina comes back at rest while music plays by a burning fire near
## (Music.step sets it on the server; 1.0 none).
var music_rest := 1.0
## How fast it comes back, at rest or not, under the ash falling by a volcano (Ashfall.rest; 1.0 none), found with the warmth.
var ash_rest := 1.0
## How the character looks (Looks: the skin, hair, eyes, face), {} until one is given:
## then the default's. Kept in the save, so it belongs to the world.
var looks := {}
## When the player picked them for a character that lived already (Looks.picked_at), 0: as it began.
var looks_at := 0
## How the life lived has been changing the looks (LooksLife: the build's drift, the sun's
## average, the hair's and the beard's growth), in the save.
var looks_life := {}
## How many degrees warmer the air feels to this build (LooksLife.effects).
var build_warmth := 0.0
var vessel := 0
var seat := 0
## Who carries this player on their back and whom they carry (numbers of players, 0 nobody; Carries). Not kept in the save.
var carried_by := 0
var carries := 0
## The ride along a zip line this player is on (ZipLine.start), {} for none (Zips). Not kept in the save.
var zip := {}
## The animal this player rides (Riding): its number (0 none) and species; whether it is spent and only walks, the share of its
## gallop it keeps with its load, and whether it gallops now (on the server: may, while it has strength). Not kept in the save.
var steed := 0
var steed_kind := ""
var steed_tired := false
var steed_slow := 1.0
## Whether they drive it from a cart (Body.wheels).
var steed_cart := false
var gallop := false
## The current of the river where the body is (Currents), in cells a second: set on
## the server's (Session), told to the client's copy (Protocol.FLOW); Body.flow.
var flow := Vector2.ZERO
## What the weather does to the body now (the person tab's state, Protocol.EFFECTS): the
## felt parts of the last warmth step (_warm: air, fire, clothes, roof, felt in all, in
## degrees, swimming, what a shut room adds to its roof), [] before the first; how far walking into the weather holds the body
## back (0..1, Vitals.step's toil); and the thing that gave each timed effect of food or
## drink (Vitals: "gold", "warm", "vigor", "calm", "visions", "mend", "drunk", and "spores" in the eyes -> its id, "" for no
## thing: golden health asleep by a fire). Not saved: a loaded world shows plain pictures.
const FELT_PARTS := 7
var felt: Array = []
var walk_toil := 0.0
var sources := {}
## How much of the slowing of an overloaded bag (Inventory.speed_factor) a vessel feels:
## the water carries the rest.
const LOAD_AFLOAT := 0.5
## What the vessel ridden carries, kg (its cargo, Vessels): kept by the rules on the server
## (ActionsBoat.step_boats), by Main from the client's copy (Boats.store_of). Not saved.
var cargo_kg := 0.0
## Where the body is, in world units (see _where).
var position: Vector3:
	get:
		return _where()
var _nagged := {}
## Seconds until a fire burns the body again (see BURN_PAUSE).
var _burn_wait := 0.0
## Seconds until a plant pricks the body again (see PRICK_PAUSE).
var _prick_wait := 0.0
## The cell the body's spot was last asked of, the seconds until it is asked again
## (SPOT_EVERY) and the seat it found there (Placed.seat_near).
var _spot_cell := Vector3i.ZERO
var _spot_wait := 0.0
var _spot_seat := 1.0
## Seconds and days of play since warmth and spoiling were last worked out (WARM_EVERY).
var _warm_wait := 0.0
var _warm_days := 0.0
## Seconds to the next sneeze while ill with a cold (Character._sneezes; 0: not counting).
var _sneeze_in := 0.0
## The lights lit, by item id: the seconds each one lit has burned (see _burn_light),
## the first for the first hand that holds one. Kept in the save.
var burning := {}
## The last seconds of the last light of a stack are told of (it is about to go out).
const BURN_WARN := 20.0
## A copy of the character (a client's) learns of a light burning this often, in
## seconds, besides when one burns out.
const BURN_TELL := 5.0
## Seconds of one step of the body (Vitals.step) within a longer frame.
const VITALS_STEP := 0.05
## Physique (the skill of role `endure`) grows by its `each` points for every health lost,
## and by ENDURE_HARDSHIP a second spent hungry, thirsty, cold or hot.
const ENDURE_HARDSHIP := 0.25
## Strength (the skill of role `carry`) grows by a point a second of walking with at
## least CARRY_FROM of the carrying limit on the back, CARRY_OVER points past the limit.
const CARRY_FROM := 0.7
## The share of the walking pace left to one with another player on their back, with no strength and with the most.
const BACK_PACE := 0.55
const BACK_PACE_MOST := 0.85
const CARRY_OVER := 2.0
## Asleep by a fire, the body gets FIRE_SLEEP_GOLD golden health that lasts
## FIRE_SLEEP_TIME seconds (Vitals.fortify).
const FIRE_SLEEP_GOLD := 10.0
const FIRE_SLEEP_TIME := 300.0
## Sitting by a burning fire golden health grows this much a second, up to FIRE_SLEEP_GOLD
## (Character._warm, backlog 2н item 3).
const FIRESIDE_GOLD := 1.0 / 6.0
## Game days a death's sack lies before it is gone with what it holds (plan/design/
## character.md «Смерть»: 5 days, about 3 h 20 min at the default 40-minute day; backlog 2р item 1).
const SACK_DAYS := 5.0
## Real seconds a death's sack is kept for its owner and their team alone (backlog 2р item 2):
## then the land's rights say who else may take it (WorldActions.may_take_sack).
const SACK_SAFE := 300.0
const Dice := preload("res://src/shared/game/dice.gd")
## When each of `sacks` is gone, in game days (Clock.now), in the same order; INF for a
## sack of an old save (it stays).
var sack_ends: Array[float] = []
## The level (cells) the feet last stood on, for the height of a fall (_fall); -INF
## before the body has stood anywhere since it came (a new life, a teleport).
var _ground_y := -INF
## Where the feet were at the last update, in cells; INF before the first.
var _prev_y := INF


func _init() -> void:
	# A method, not a lambda: a lambda would keep the character, and the world it
	# holds, alive through its own bag after the scene is gone.
	inventory.changed.connect(_on_bag_changed)
	skills.changed.connect(_on_skills_changed)


func _on_bag_changed() -> void:
	state_changed.emit()


## The carrying limit follows strength (SkillSet.carry_bonus), on the server and on a
## client's copy alike; the bag is told only when the limit really moves (a level).
func _on_skills_changed() -> void:
	var limit := Inventory.WEIGHT_LIMIT + skills.carry_bonus()
	if inventory.weight_limit != limit:
		inventory.weight_limit = limit
		inventory.changed.emit()


## Where the body stands, in world units: the owner keeps it.
func _where() -> Vector3:
	return Vector3.ZERO


## Tells the player `text` at once (on the client a line under the clock).
func say(_text: String) -> void:
	pass


## Says `text`, at most once in NAG_INTERVAL for the same `reason`.
func nag(reason: String, text: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _nagged.get(reason, -100.0) < NAG_INTERVAL:
		return
	_nagged[reason] = now
	say(text)


## Fills the bag of a character new to the world with what the start gives (its `bag`). Their life begins here, not with
## their first frame (update): the client hears when with the first state it is told, else it had to wait for a change of
## the bag, and the line of the first day (NextStep) took every newcomer for one who had lived here long.
func start_bag() -> void:
	born = _now()
	for id: String in Starts.START.bag:
		inventory.add(id, Starts.START.bag[id])


## Picks the place to come back to after death, once the things of `camp` (Placed)
## are put down; a new one is told (state_changed), so a copy learns it. On a server `start` is where
## newcomers come in (the welcome's "spawn"): beside the campfire of its camp, or there itself once that fire is
## gone, never at a fire some player put down (decision 243: everyone came back at a stranger's).
func find_home(camp, start := Vector3.INF) -> void:
	var fire: Variant = null
	if start.is_finite():
		for e: Dictionary in camp.camp_things(Vector2(start.x, start.z) / CELL):
			if e.item == camp.CAMPFIRE:
				fire = e.cell
	else:
		fire = camp.cell_of(camp.CAMPFIRE)
	var was := home
	if fire is Vector3i:
		home = (Vector3(fire) + Vector3(2.5, 0.0, 0.5)) * CELL
	else:
		home = start if start.is_finite() else position
	if home != was:
		state_changed.emit()


## Water (Vitals units) the vessels in the bag gather a second under the open sky in a
## downpour (rain 1; less in a lighter rain), and what is gathered but not yet poured.
const BAG_RAIN := 0.25
var _bag_rain := 0.0


## Counts `n` more of `stat` in this life's statistics (see `life`).
func note(stat: String, n: float = 1.0) -> void:
	if n != 0.0:
		life[stat] = life.get(stat, 0.0) + n


## The clock in game days, for how long a life lasts.
func _now() -> float:
	return clock.day + clock.time_of_day


## Lays a thing of `kind` (an item or a sack, see WorldData.drops; `data` how many, a
## sack's stacks, or {"n", "worn", "q"} for a worn tool or things of a quality, see
## Inventory.drop_data) at the feet, on the floor under them (in a house or a cave, not on
## what is over the head); returns where.
## A sack lies until `until` (game days, Clock.now; below 0: for ever) and knows who died
## there (`grave`, see grave_of); one nobody gets to there is taken on by Sacks.
func lay(kind: String, data: Variant, until := -1.0, grave := {}) -> Vector3:
	var p := position
	var h: float = world.ground_height(p.x / CELL, p.z / CELL, floori(p.y / CELL + 0.01))
	var at := Vector3(p.x, h * CELL if h >= 0.0 else p.y, p.z)
	world.add_drop(kind, at, Dice.angle(), data, until, grave)
	return at


func is_dead() -> bool:
	return not death.is_empty()


## Seconds of breath left under the water (Vitals.air).
func air_left() -> float:
	return vitals.air


# --- What the client's modules ask of the character (UI-4: one step, not its parts) -------

## How many of `id` the bag holds (Inventory.count).
func count(id: String) -> int:
	return inventory.count(id)


## The bag's slots (Inventory.slots): read, never changed by the caller.
func slots() -> Array:
	return inventory.slots


## Whether the character sleeps (Vitals.asleep).
func asleep() -> bool:
	return vitals.asleep


## Whether the body may fall asleep (Vitals.sleepy).
func sleepy() -> bool:
	return vitals.sleepy()


## Whether a fishing line is cast (`line`).
func line_cast() -> bool:
	return line.is_finite()


## Whether the character has a home to come back to (`home`).
func has_home() -> bool:
	return home.is_finite()

# --- What the rules ask of the one who acts (GAME-4) ---------------------------------
# The owner (server Player, client Character) fills these in; the rules call them with no guard.

## The cell the feet are in.
func feet() -> Vector3i:
	return Vector3i.ZERO


## The column step the body faces (one of 8 ways).
func facing_step() -> Vector2i:
	return Vector2i.ZERO


## Whether the body is being moved.
func moving() -> bool:
	return false


## Whether the body takes up cell `_cell`.
func overlaps_cell(_cell: Vector3i) -> bool:
	return false


## The item in the hand in use, "" for nothing.
func held() -> String:
	return ""


## The item in the hand not in use, "" for nothing.
func other_hand() -> String:
	return ""


## The record of what the hand in use holds as a tool (see Tools.of).
func tool() -> Dictionary:
	return {}


## Puts the body at `_to` (world units) at once.
func teleport(_to: Vector3) -> void:
	pass


## The owner's part of coming back: puts the body at `at`.
func _came_back(_at: Vector3) -> void:
	pass


## Whether the character steps quietly (see QUIET_PACE): the wary beasts notice them
## nearer. One in a vessel or swimming splashes, a dead one is no threat anyway.
func quiet() -> bool:
	return pace <= QUIET_PACE and riding == "" and not is_dead() and body != null and (not body.swimming or body.under())


## Follows the share of the pace the stick asks for over `delta` seconds (see pace).
func follow_pace(delta: float) -> void:
	pace = lerpf(pace, asked_pace(), 1.0 - exp(-delta / QUIET_SETTLE))


## The share of the walking pace the stick asks now, 0..1: the body's own (the client's;
## the server's Player takes what the client tells, see there).
func asked_pace() -> float:
	return minf(body.move_input.length(), 1.0) if body != null else 0.0
