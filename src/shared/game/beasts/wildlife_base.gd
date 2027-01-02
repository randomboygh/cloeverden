extends RefCounted
## The first part of Wildlife (wildlife.gd is the last and tells what the animals do): the
## numbers of how they live and move, the Animal itself, the world they are in, and what
## the other parts ask of the ground and of the list: the floor and the water under a
## point, an animal added, taken out and counted. The chain: wildlife_base ←
## wildlife_spawn ← wildlife_move ← wildlife_fight ← wildlife_day ← wildlife; a part calls only itself
## and the parts before it.

const Body := preload("res://src/shared/game/player/body.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Natures := preload("res://src/shared/content/natures.gd")

## Every this many seconds the chunks made since get their animals (_populate_chunk) and
## those whose ground is forgotten go (_leave); every RESPAWN_EVERY the eaten are
## made up for (_refill).
const SETTLE_EVERY := 1.0
## The most chunks given their animals in a frame, and kinds made up for (_settle_new,
## _refill_some): a teleport or a respawn lets the animals of some hundred chunks come.
## Six chunks a frame for a second or two after a jump into new land were some 15 ms a frame on a phone (WA-034), and
## with a hundred kinds two took 2 to 4 ms of a desktop's (2026-12-29); the nearest come first.
## A count, not a time: the draws of the seeded numbers stay the same on any machine.
const SETTLE_MOST := 1
const REFILL_MOST := 2
const RESPAWN_EVERY := 15.0
const CELL := WorldData.CELL
## Animals walk slopes and hop up a sheer step of one cell, not of two.
const MAX_STEP := 0.55
## One that goes up higher ledges (its species' `step_cells`: a goat) leaps onto them: for so many seconds, so high in the
## middle of it (world units).
const LEDGE_TIME := 0.32
const LEDGE_HIGH := 0.35
## Fleeing it looks for higher ground: how far it runs before it looks again (world units, as the others), which ways it looks
## (radians off straight away from the threat, that one first), and how many units of height a ledge is worth that what hunts
## it does not go up.
const FLEE_FAR := 6.0
const FLEE_TURNS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0]
const LEDGE_WORTH := 1.0
## The share of its species' `speed` an animal walks at when nothing hurries it.
const STROLL := 0.25
## And at this share a walker goes up to a meal it sees.
const MEAL_PACE := 0.45
## The same of a fish.
const SWIM := 0.3
## How near (cells) to a fence or a shut gate an animal comes (see _fenced): about half its
## body, so a fast one does not slip through the rails between two steps.
const FENCE_GAP := 0.25
## The cells of air a tame one needs over the floor to walk in under a roof (_floor_for).
const HEAD_ROOM := 2
## The square around each of the people where the eaten are made up for, in cells each
## way, and in world units (ROAM); the chunks within it are looked at for new ones made.
## A kind's `count` lives on each such square (ROAM_CHUNKS chunks).
const SPAWN_REACH := 80
const ROAM := SPAWN_REACH * CELL
const ROAM_CHUNKS := float(SPAWN_REACH * 2 * SPAWN_REACH * 2) / (WorldData.CHUNK * WorldData.CHUNK)
## Places tried for one animal to come.
const SPAWN_TRIES := 40
## How near the people no animal comes when its chunk is made (world units); those that
## make up for the eaten come past a screen (NEAR).
const START_AWAY := 8.0
## The biomes of a chunk are looked at on a grid of this many points each way.
const BIOME_SAMPLES := 2
## The water of a chunk is looked at on every this many columns each way (_water_share).
const WATER_STEP := 2
## The eaten are made up for only while a kind is short by more than this.
const REFILL_SLACK := 1.0
## How many animals there are, as a fraction of what the kinds' `count`s say (user,
## 2026-11-22: ten times rarer; a world of sparse wildlife). `Wildlife.density` starts
## here; the tests that want a crowd raise it.
const DENSITY := 0.1
## A fish's `count` (see under_ice_swimmer) lives on this many chunks' worth of water deep
## enough for it (see _water_share), not on a square of the land, and DENSITY does not thin
## it (the tests' `density` does, as a share of DENSITY): so each pond, lake and river has its schools whatever land lies round it (user,
## 2026-11-27: no fish in any of four waters, the count of the square spent on its land).
const FISH_WATER_CHUNKS := 16.0
## The sea's water counts this much of a lake's or a river's for the fish (most of the sea
## is far from the shore, and there is a lot of it), and a chunk with a pond or a stretch
## of a river in it (at least FISH_WATER_SEEN of its looks) counts at least FISH_WATER_LEAST
## of a chunk of water (all of it), so a small pond is not left without fish.
const FISH_SEA := 0.2
const FISH_WATER_SEEN := 2
const FISH_WATER_LEAST := 1.0
## Animals no one looks at (`near` off) move and think in steps of FAR_STEP seconds
## instead of every frame: most of them are far away, and each step looks up the
## ground under them.
const FAR_STEP := 0.1
## Those farther than OUT_MARGIN past every screen (`out`, see look_from) step this
## seldom: none of them can walk into sight within a step, and they are most of the
## animals, so their steps were most of the animals' time (a phone's frame, 2026-11-15).
const OUT_STEP := 0.4
const OUT_MARGIN := 6.0
## Those no one looks at think this many times less often (their thinking looks through
## the animals of the kinds they care about, ~half their cost); one coming into
## view thinks within NEAR_THINK seconds.
const FAR_THINK := 2.0
const NEAR_THINK := 0.2
## World units from a player within which an animal is looked at (`near`, see
## look_from) when the player's screen is not known, and the most of a screen's half
## size taken: it moves every frame, the others step now and then. The screen of a phone
## or a desktop shows at most about 25 units from the player to a corner, so a circle of
## this radius holds what any screen shows and little else (the near ones cost: a frame
## each, and the jostle grows with their number).
const NEAR := 28.0
## The widest body's half width (see radius): past it no two animals meet.
const MOST_RADIUS := 0.6
## Flyers: how far they fly to another place, in world units, and how far from a
## threat; how high they fly above the ground and crowns, and over how much of the
## way's end they come down.
const FLIGHT := 14.0
const FLIGHT_AWAY := 12.0
const CRUISE := 2.5
## Before rain (Clock.rain_coming, a sign of nature) birds fly low: no higher than this
## over the ground and the crowns.
const CRUISE_LOW := 0.6
const DESCENT := 4.0
## Chance a resting flyer flies over to another place each time it thinks.
const FLY_CHANCE := 0.05
## Chance a walker that likes some plants looks for them when it picks where to go.
const GRAZE_CHANCE := 0.3
## The same for one that loves some plants (`loves`), and how far it looks for them.
const LOVE_CHANCE := 0.6
const LOVE_REACH := 10.0
## It stands this many times longer on a plant it loves.
const LOVE_LINGER := 3.0
## How far a climber looks for a tree to run up from a threat, in world units; how
## fast it goes up and down the trunk, in world units a second; and how many seconds
## it stays up there once the threat is gone, before it comes down.
const CLIMB_REACH := 6.0
const CLIMB_SPEED := 2.0
const STAY_UP := Vector2(4.0, 10.0)
## A swimmer keeps this far under the water surface, in cells.
const DIP := 0.35
## A fish (see dives) swims at a depth of its own, between DIP and DEEPEST cells under
## the surface and at least BED_GAP cells over the bed; it goes up or down at DIVE_SPEED
## world units a second. With a new way it takes a new depth DIVE_CHANCE of the times;
## it dives to the deepest from a threat, and to the bait on a line, HOOK cells under the float (so the
## float is seen over the fish that bites).
const DEEPEST := 3.0
const HOOK := 1.5
const BED_GAP := 0.3
const DIVE_SPEED := 0.35
const DIVE_CHANCE := 0.5
## A flock keeps within this many world units of its lead.
const FLOCK_REACH := 1.5
const FLOCK_GAP := 4.0
## How fast bodies pick up and lose speed, in their speeds a second: on the ground and
## in the water (faster in flight from a threat), and in the air.
const GRIP := 3.0
const FLEE_GRIP := 6.0
const AIR_GRIP := 2.0
## A body slows down over the last this many seconds of its way at full speed, to a
## quarter of it.
const BRAKE := 0.4
## A flyer climbs at most this much for each unit flown, and up or down at this share
## of its speed.
const CLIMB := 0.6
const RISE := 0.6
## A wanderer that got where it went stands there this many seconds, half the times.
const LINGER := Vector2(1.5, 5.0)
## The share of its sight within which a person startles one that fears people, and the
## share of that for a person stepping quietly (Character.quiet: stalking, the user's pick
## 2026-12-02; see Wildlife.notice); a fish's, to which one standing in the water is a post:
## nearer than a leister reaches, else none but the run's could be struck.
const WARY := 0.6
const QUIET_NOTICE := 0.5
const FISH_NOTICE := 0.2
## A swimmer that comes ashore keeps within this many world units of the water it was
## last in, and wanders this far at a time.
const SHORE := 4.0
const SHORE_WALK := 3.0
## The share of its wanderings it may go ashore in, for one that swims and one that hops.
const SHORE_SWIM := 0.15
const SHORE_HOP := 0.7
## A flyer that swims takes off only from a threat this near, in its sights; a farther
## one it swims away from. It flies over to another place this much less often.
const SWIM_SCARE := 0.4
const SWIM_FLY := 0.1
## The share of its pace at which a bird that fishes goes up to its prey on foot.
const FISHING_PACE := 0.3
## The ways round a point the water by it is looked for in (by_water).
const WATER_SIDES: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
## A leap of one that hops: how long it takes, how high it goes (world units), how
## much faster than its speed it carries, and the rest between two (seconds, half that
## in flight).
const HOP_TIME := 0.35
const HOP_HIGH := 0.25
const HOP_BURST := 2.0
const HOP_REST := Vector2(0.3, 1.2)
## A chase (plan/design/creatures-ai.md, «Сценарии взаимодействия» 2): seconds of a hard run
## (fleeing or hunting) for one whose species has no `stamina`; spent, it goes at TIRED of its
## speed and gets its wind back BREATHE times as fast as it lost it while it does not run.
const STAMINA := 10.0
const TIRED := 0.6
## One hurt to half its health or less goes at this share of its speed; one with fewer than LIMP_LEAST of health never limps.
const LIMP := 0.6
const LIMP_LEAST := 4
const BREATHE := 0.5

## An animal came into the world, or was eaten and is gone.
signal born(a: Animal)
signal gone(a: Animal)
## A paw of animal `a` came down at `at` walking along `dir` (the left one or not);
## `size` is how big the print is, by the animal's mass.
signal stepped(a: Animal, at: Vector3, dir: Vector2, left: bool, size: float)
## Animal `a` bit `who`, one of the people (see _land_bite).
signal bit(a: Animal, who)
## Animal `a` took `damage` health off `who`, one of the people (see _land_bite).
signal mauled(a: Animal, who, damage: float)
## Wild animal `a` limps from now on, or no more (Animal.limps).
signal limped(a: Animal)
## Beast `a` that came by night for tame animal `prey` (Animal.raid) took it.
signal carried_off(a: Animal, prey: Animal)
## A tame companion was struck or caught and flies away to heal (WildlifeCompany.wound).
signal wounded(a: Animal)


class Animal:
	## Its number in the world, by which a client's copy knows it (see Protocol.SNAP).
	var id := 0
	var kind := ""
	var pos := Vector3.ZERO
	var target := Vector3.ZERO
	var state := "wander"
	## Why it does what `state` says, for the AI's debug (mind): what it flees ("person",
	## "fire", "hurt", "alarm" — one of its flock fleeing — "scarecrow", or the kind of the animal), what
	## it hunts (the kind), "graze", "lead", "owner", "peck" (on its way to a ripe bed) and "pecking"; "" for
	## nothing in particular.
	var cause := ""
	var hunger := 0.0
	var think := 0.0
	var prey: Animal = null
	## The way it faces, 1 east and -1 west.
	var facing := 1.0
	## Way walked since the last footprint, and which foot made it.
	var stride := 0.0
	var left := false
	## Someone looks at it (within NEAR of one of the players, see look_from), so it
	## moves every frame; set by the owner before update().
	var near := true
	## No one is about to see it either (farther than OUT_MARGIN past every screen): it
	## steps every OUT_STEP instead of FAR_STEP; set with `near`.
	var out := false
	## Its body's half width on the ground (see radius), kept from the species.
	var radius := 0.0
	## Time gathered since the last step while not near (see FAR_STEP); 0 right after
	## a step.
	var away := 0.0
	## Time from the last step to the next one while not near: FAR_STEP, less what the
	## last one came late, so each animal keeps its own beat.
	var wait := FAR_STEP
	## It took a step this update (the client walks its picture).
	var moving := false
	## Its velocity over the ground (x east, y south), in world units a second.
	var vel := Vector2.ZERO
	## Seconds it stands where it came before it wanders on.
	var idle := 0.0
	## One that hops: how far into a leap it is, 0..1 (0 between leaps), the rest left
	## before the next one, and how high above `pos` the leap has it now.
	var hop := 0.0
	var hop_rest := 0.0
	var lift := 0.0
	## Seconds left of a leap onto a ledge or down from one (LEDGE_TIME; its species' `step_cells`).
	var ledge := 0.0
	## A swimmer that comes ashore: where it last was in the water.
	var home := Vector3.ZERO
	## Where its flight began: it climbs away from there.
	var from := Vector3.ZERO
	## Which of its species' tints it is drawn in.
	var tint := 0
	## A flyer is in the air, or sits in a tree crown (a climber too).
	var flying := false
	var perched := false
	## A climber on its way to the tree its target is on top of.
	var climb := false
	## A climber up a tree (perched): where it stood at the trunk's foot, which it
	## comes down to (INF: not up a tree), and its spot on top of the crown.
	var foot := Vector3.INF
	var crown := Vector3.ZERO
	## The one it follows in its flock, null for a lead or one alone, and its own
	## place in the flock around the lead.
	var lead: Animal = null
	var spot := Vector3.ZERO
	## Where the threat it flees from was, for its flock to take fright too.
	var fear := Vector3.ZERO
	## Hits of power 1 it takes yet (its species' `health`; 0: it cannot be hit).
	var health := 0
	## Seconds it keeps fleeing from where it was last hit (see hurt), and that place.
	var hurt := 0.0
	var hurt_from := Vector3.ZERO
	## Eaten or killed, out of the world.
	var gone := false
	## Another took it whole (_take): no body of it comes.
	var taken := false
	## The garden it lives in (a record of Gardens), {} for none, and the seconds it goes on to the plant it chose.
	var garden := {}
	var strolls := 0.0
	## The frame of its picture drawn (on the client, see Creatures).
	var frame := 0
	## A flyer's last cell under it and the top of the ground or crown there (see
	## _canopy), looked up again only in a new cell.
	var over := Vector2i(1 << 30, 0)
	var below := 0.0
	## Where a walker last looked up the floor under it and what it found (see _move):
	## looking it up costs the most of a step, so it is kept for the next few.
	var looked := Vector3(INF, 0.0, INF)
	var floor_y := 0.0
	## Whether that floor is the water's (a swimmer swims there).
	var floor_wet := false
	## A fish lured by the float of a fishing line swims there and stays (Fishing sets
	## and clears it); INF none.
	var bait := Vector3.INF
	## A fish (see dives): how deep under the surface it swims (world units), the depth it
	## goes to, and how deep the water is under the surface where it last looked at
	## its floor (see _look_floor).
	var dip := DIP * CELL
	var dip_to := DIP * CELL
	var room := INF
	## Seconds a fish still swims beneath a hull, having found no water to go round it in (WildlifeHulls).
	var beneath := 0.0
	## Tamed (Taming): the number of its owner (Player.id), -1 for a wild one, and the name the
	## owner went by when last in the world; where it
	## was told to stay (INF: it follows its owner); when it last ate from a hand and when it was last shorn or milked
	## (days of the Clock).
	var owner := -1
	var owner_name := ""
	var stay := Vector3.INF
	var fed_at := -INF
	var shorn_at := 0.0
	## What binds it to people (Bonds): how far it trusts them, 0..1, a wild one's to the taming, and how much of that came of
	## their standing calmly near; a tame one's nature (Natures) and its name (a key or a player's own word), the day it is with
	## its owner from (-1 not known), whether it was born to them, its parents' names, and when it last had a treat.
	var trust := 0.0
	var calmed := 0.0
	var nature := ""
	var name := ""
	var since_day := -1
	var born := false
	var mother := ""
	var father := ""
	var treat_at := -INF
	## Kept in a yard (Yard: a tame one whose species `eats`): the days of food and of water it
	## carries, when it was last stroked (days of the Clock); how much of the land round where
	## it stays feeds it (0..1) and whether open fresh water lies there, as seen at `land_at`; the
	## point beside the feeder or the waterer it walks to (INF: to none), that thing's cell and the
	## seconds it has to get there.
	var food := 1.0
	var drink := 1.0
	var stroked_at := -INF
	var pasture := 0.0
	var by_water := false
	var land_at := -INF
	var going := Vector3.INF
	var going_to := Vector3i.ZERO
	var going_left := 0.0
	## The days it had nothing to eat, of those one of its owner's was in the world (Yard, its species' `starves_days`).
	var hungry := 0.0
	## Its days there (Yard): the clock's days up to which it was looked at (-1 before the first look);
	## the days of good keeping of them, added up, by which it lays, sheds and grows up; whether an egg
	## of it waits to be laid, and whether it slept its last night in the open. `still`: told to sit
	## where it is, asleep or on its eggs (see _decide). The nest it broods in (a cell, null none) and
	## the days it did; the coop it is in (a cell, null: out, see house).
	var lived := -1.0
	var good := 0.0
	var due := false
	var rough := false
	var still := false
	var brood: Variant = null
	var brooded := 0.0
	var coop: Variant = null
	## The days it carried its next young one (Yard, its species' `bears_days`), whether it has its mate and room for one more
	## there, as last looked at (days of the clock); its way to where it lies down tonight or out in the morning (its
	## species' `roost: fold`): WayHome, null when it is on none.
	var bears := 0.0
	var mated := false
	var mate_at := -INF
	var home_way = null
	## Its droppings not left yet, in pieces, and whether it left them since the last midnight (Yard, its species' `dung`).
	var dung := 0.0
	var fouled := false
	## A bird that keeps its owner company (WildlifeCompany, Companions): why it is off or on its way ("" it is not; "find" for
	## a thing, "heal" its wound, "back" on its way home), when it is back (days of the clock) and when it goes for the next thing
	## (-1: not known yet), the seconds of its way off or home yet, the thing in its beak ("" none), and the seconds of its
	## alarm left.
	var leaves := ""
	var back_at := -1.0
	var finds_at := -1.0
	var trip := 0.0
	var carries := ""
	var alarm := 0.0
	## A dog (WildlifeDog): when it gets up, beaten (days of the clock, -1 it is on its feet), the seconds before it barks again,
	## the beast it last barked at, the beast it leads its owner to and the seconds left of that, how long it has stood by them,
	## the quality of the prey in its mouth (`carries`).
	var lies_till := -1.0
	var bark_wait := 0.0
	var warned_of := -1
	var seeks: Animal = null
	var seek_left := 0.0
	var sat_for := 0.0
	## The drive (Drive) it is in, as the dog or one of the flock (WildlifeDrive), null for none, whether it is at a gate now with the others; and where it last lived by a feeder
	## (Yard.home_of_kept), INF not known.
	var drive = null
	var squeezes := false
	var lived_at := Vector3.INF
	## A house cat (WildlifeCats): the point over the floor it lies at, on a bed or by a fire (INF: it is on its feet), and where it
	## stood on the floor before; its way (CatWay, null: straight on), and the place it found no way to, till when it does not look again.
	var lies_on := Vector3.INF
	var foot_at := Vector3.ZERO
	var way = null
	var lost_way := Vector3.INF
	var lost_till := -1.0
	## Those of the mountains (WildlifeHeights): the seconds it soars yet and the middle of its ring; the seconds it runs home from
	## a threat or hides there yet; the male it stands up to and the seconds of that left, or of the rest after it.
	var soar := 0.0
	var round_at := Vector3.ZERO
	var hide := 0.0
	var rival: Animal = null
	var spar := 0.0
	var carries_q := 0
	## One that roots the ground (Rooting): when it last dug a thing up (days of the clock, -1 not known yet), the spot it goes to
	## or roots at (INF none), how many seconds it has rooted there, and those before it looks for a spot or gives this one up.
	var rooted_at := -1.0
	var digs := Vector3.INF
	var dug := 0.0
	var dig_wait := 0.0
	## Those of the caves (WildlifeCaves), a bat: its place under the vault, its flock's way out from there to the open sky (its
	## lead's), how far along it the bat is, and over whose head it circles (null: nobody's).
	var roost := Vector3.INF
	var trail := PackedVector3Array()
	var trail_at := 0
	var mob = null
	## Where it is, by the name a person has it: whom a beast fights (`foe`) is a person or a dog.
	var position: Vector3:
		get:
			return pos
	## Ridden (Riding, its species' `rides`): the number of the player on it (0 none), the saddle on it (a slot of a bag, []
	## none), its saddlebags (their slot, and an Inventory of what they hold, null none; Tack), and the share of its strength
	## for a gallop left, 0..1.
	var rider := 0
	var saddle: Array = []
	var bag_slot: Array = []
	var bags = null
	var breath := 1.0
	## A beast that came by night for a tame one asleep in the open (Yard): that one, null for none; whether no
	## fence stops it on the way there and back.
	var raid: Animal = null
	var over_fences := false
	## The way of one a fence does stop (its species' `raid_fenced`): WayIn, null for the others.
	var raid_way = null
	## The cell of the trap for large beasts it is in (WildlifeTraps), null for none.
	var trap: Variant = null
	## Attacks (see _fights): the one of the people it goes for (null: none), whether it
	## hunts them (else it defends itself or its ground), the seconds its fury lasts yet,
	## the seconds it leaves the people be after a fight, the seconds of its warning left,
	## the seconds of a bite left before it lands, the seconds before it may
	## bite again, the bites it landed in this fight, and who hit it last (null: no one of
	## the people).
	var foe = null
	var hunting := false
	var rage := 0.0
	var calm := 0.0
	var warn := 0.0
	var bite := 0.0
	var bite_wait := 0.0
	var bites := 0
	## Its blow under way (WildlifeStrikes): the way it goes, whether it met anybody yet, where the one it goes for was a step ago
	## and how they go (world units a second).
	var aim := Vector2.ZERO
	var struck := false
	var foe_was := Vector3.INF
	var foe_vel := Vector2.ZERO
	## Its pack round somebody (WildlifePack): the seconds it only goes round them yet, those it has waited while they are where it
	## does not go, which way round it goes, and the day it last howled on.
	var stalk := 0.0
	var siege := 0.0
	var spin := 1.0
	var howled := -1
	## Seconds of a hard run left in it (see STAMINA); spent, it goes slower.
	var wind := STAMINA
	## Hurt to half its health or less: it goes slower (LIMP) and leaves a trail everybody reads; the part of a point of health
	## it has mended (WildlifeDay).
	var limps := false
	var mend := 0.0
	## Its day (WildlifeDay): how thirsty it is (0..1), the bank it goes to drink at, the seconds left of its way there or
	## of its drinking; the spot under a crown it stands on while it rains (INF none) and the seconds before it looks for one again.
	var thirst := 0.0
	var pool := Vector3.INF
	var errand := 0.0
	var cover := Vector3.INF
	var cover_at := 0.0
	## Looking at someone who came near (`alert`): the seconds since they last moved, where that was, and the seconds it minds them no more.
	var alert := 0.0
	var watched := Vector3.INF
	var eased := 0.0
	## The beast's body it eats (Wildlife.bodies: [chunk key, the drop]), [] for none.
	var meal := []
	## Food it scented and goes to, or eats at (WildlifeForage.Fare, null for none); the seconds before it scents about again,
	## the days before it goes for food again, the seconds it minds no meat it sees but cannot get at, and those it has eaten
	## at a piece of it.
	var fare = null
	var sniff := 0.0
	var full := 0.0
	var balked := 0.0
	var chewed := 0.0
	## The ripe bed a bird that pecks (its species' `pecks`) comes down on or pecks (a cell), null for none.
	var bed: Variant = null
	## On a run (WildlifeRun): the phenomenon that brought it ("" for one that lives here), its way over the ground, the
	## share of its speed it goes at, whether it waits under a step of the water, whether it stays where the river begins,
	## whether it goes down the river again, and by which bank it keeps (1 or -1, 0 by none).
	var run := ""
	## The number of the flock it came with (WildlifeFlight.flocks), 0 for one that lives here.
	var flock := 0
	var course := Vector2.ZERO
	var pace := 1.0
	var under := false
	var at_top := false
	var down := false
	var bank := 0
	## A leap out of the water (`hop` is how far into it it is): from where, the way, how far along it, how much higher the
	## water is there, how high over the line between the two it goes, its seconds, and whether it falls back; the seconds
	## before it may leap again, or before it goes down from where the river begins.
	var leap_from := Vector3.ZERO
	var leap_way := Vector3.ZERO
	var leap_far := 0.0
	var leap_rise := 0.0
	var leap_high := 0.0
	var leap_time := 0.0
	var leap_back := false
	var leap_rest := 0.0
	## Where it last looked at the water ahead of it.
	var ahead_from := Vector3.INF
	## Its home (WildlifeHomes, its species' `den`): the cell of it (null: none; a mate's is its lead's), how many places were
	## tried for one, the seconds it has been on its way there, and those it stays up after it was woken in it.
	var den: Variant = null
	var den_tries := 0
	## The game day it loses what its kind `casts` next (WildlifeHomes._cast), -1 not known yet.
	var cast_at := -1.0
	var homing := 0.0
	var woken := 0.0
	## The mother of a young one born in the wild (null: none, or she is gone), the young of a mother, and the spring she last
	## had (or did not have) them.
	var dam: Animal = null
	var litter: Array[Animal] = []
	var littered := -1

	## In its home, out of sight and out of reach.
	func inside() -> bool:
		return state == "den"

	## Off the ground, out of reach of those that walk; or in its home (state "den").
	func aloft() -> bool:
		return flying or perched or state == "den"


var world
## The things placed (Placed): its burning fires and lights set down keep the animals off
## (see _find_fires); null for none.
var placed
## The layout of the land (LandLayout: `lay_out`), for the biome of a column, where
## species keep to their biomes; null when any ground will do.
var gen
## The clock, for the daylight that sets who is active.
var clock
## The rules of play (Rules): `animal_attacks` lets the animals go for the people; null
## lets them.
var rules
## The shields held up (Guards), null in a test without them.
var guards
## Those the animals see as people (threats to the wary, see AiRules.HUMAN): anything
## with a `position` in world units. The chunks around them get their animals (see _settle_new).
var people := []
var animals: Array[Animal] = []
## The tame ones in their coops (house, Yard): out of `animals`, the same ones till they come out.
var housed: Array[Animal] = []
## See DENSITY.
var density := DENSITY
var rng := Dice.fresh()
var respawn_timer := 0.0
var _settle_timer := 0.0
## The chunks that got their animals: for each, by kind, its share of a kind's `count`
## (its share of ROAM_CHUNKS times the share of it that is the kind's biomes).
var _settled := {}
var _daylight := 1.0
## What each kind is to each (see _sees), worked out from AiRules once.
var _seen := {}
## The kinds that may come into a chunk, by the biomes it has (WildlifeSpawn._kinds_in).
var _kinds_by_land := {}
## The kinds each kind looks for (see _cares), and the animals by kind (see _kin) with
## the count of `animals` they were made for (-1: made anew at the next _kin).
var _caring := {}
var _by_kind := {}
var _kin_of := -1
## What the people were pushed by the animals they ran into (see _jostle), in world
## units, one for each of `people` (on the client, the player's body takes it).
var pushes: Array[Vector3] = []
## The animals that stepped in the last update, in their order: only those can have
## moved since (the server's snapshots look at them, PlayerLink._snap).
var moved: Array[Animal] = []
## The animals of this frame's turn (Wildlife.step: a copy of `animals` at its start), kept between frames.
var _turn: Array[Animal] = []
## The number the last animal got (Animal.id).
var _next_id := 0
## What keeps the animals off now (see _find_fires): [middle, reach in world units, true for
## a light in a hand, true for flames on the ground], and the seconds until it is looked for again.
var _fires: Array = []
var _fire_timer := 0.0
## The scarecrows set down (an item's `scares_birds`), looked for with the fires: [middle, reach in world units].
var _scarecrows: Array = []
## The rules of the beds (WorldActions: ActionsFarm.bird_bed, peck), for the birds that peck; null for none.
var farm
## Whether start ran, and the tamed animals of a save waiting for it (see add_tamed).
var _started := false
var _kept_tame: Array = []
## What the made up for is still to do (_plan_refill): [kind, share, around, cells].
var _refills: Array = []
## The people round whom it is still to be noted (_plan_refill_of), one a frame.
var _refill_round: Array = []

## A walker looks the floor up again after this much of a cell walked within one
## cell: a slope under its feet is followed a step late, less than a pixel.
const LOOK_AGAIN := 0.2 * CELL

const PERSON_WEAK := 0.4
const ARMED := 1.3
const WINTER_BOLD := 1.25
const Dice := preload("res://src/shared/game/dice.gd")


static func _within(p: Vector3, around: Vector3, reach: float) -> bool:
	return absf(p.x - around.x) <= reach and absf(p.z - around.z) <= reach


func count(kind: String) -> int:
	var n := 0
	for a in animals:
		if a.kind == kind:
			n += 1
	return n


## How many of `kind` live around the people now: its `count`, or for one that comes
## after rain that share of it as there is water in the puddles (none in winter); none
## of one not about in winter (`winter`) then, nor of one out of its `seasons`. One that goes
## with the flocks of another kind (AiRules.ESCORTS): as many as those flocks, a young one as they have young.
func wanted(kind: String) -> float:
	var spec: Dictionary = AiRules.SPECIES[kind]
	if AiRules.ESCORTS.has(kind):
		var of: Dictionary = AiRules.SPECIES[AiRules.ESCORTS[kind]]
		if of.young == kind:
			return wanted(of.id) * float(of.wild_young)
		# One goes with each flock of another kind (_spawn_group).
		return wanted(of.id) / maxf(1.0, (of.flock[0] + of.flock[1]) * 0.5)
	if not spec.get("winter", true) and clock != null and clock.season == clock.WINTER:
		return 0.0
	if not in_season(spec, clock):
		return 0.0
	if under_ice_swimmer(spec):
		return spec.count * density / DENSITY
	if not spec.after_rain:
		return spec.count * density
	if clock == null or clock.season == clock.WINTER:
		return 0.0
	return spec.count * density * maxf(clock.wet, clock.puddles)


## The one of the people who owns tamed animal `a` (their `id`), null when they are not
## here.
func owner_of(a: Animal) -> Variant:
	for who in people:
		if int(who.get("id") if "id" in who else 0) == a.owner:
			return who
	return null


## How much of species `spec` lives in biome `b` (its number, Biomes.NONE for none): 1 in one of its `biomes` (in any
## for one that names none), the share `strays` in one it `strays_to`, else 0.
static func lives_in(spec: Dictionary, b: int) -> float:
	if spec.biomes.is_empty():
		return 1.0
	if b == Biomes.NONE:
		return 0.0
	if Biomes.IDS[b] in spec.biomes:
		return 1.0
	return float(spec.strays) if Biomes.IDS[b] in spec.strays_to else 0.0


## A Vector3 of a list of three numbers read from a save, null for anything else.
static func _vector(v: Variant) -> Variant:
	if not v is Array or v.size() != 3:
		return null
	for n in v:
		if not (n is float or n is int) or not is_finite(float(n)):
			return null
	return Vector3(v[0], v[1], v[2])


## True for a flyer with no frames to hop on the ground (`hop` 0, a butterfly): it
## either flies or sits still where it landed, beating its wings (see Creatures); it
## neither hops about nor is shoved by those near it.
static func sits_still(spec: Dictionary) -> bool:
	return spec.flies and int(spec.get("hop", 0)) <= 0


## Whether the floor `a` last looked up (Animal.looked, floor_y) still serves at a world
## point: the same cell, within LOOK_AGAIN of where it looked.
func _looked(a: Animal, x: float, z: float) -> bool:
	return floori(x / CELL) == floori(a.looked.x / CELL) and floori(z / CELL) == floori(a.looked.z / CELL) \
			and absf(x - a.looked.x) + absf(z - a.looked.z) < LOOK_AGAIN


## Height of the ground at a world point, in world units; below 0 over open water.
func ground(x: float, z: float) -> float:
	return world.ground_height(x / CELL, z / CELL) * CELL


## The top of what is under x, z: the ground or a tree crown, in world units.
func _canopy(x: float, z: float) -> float:
	var top := ground(x, z)
	var leaves: int = world.leaf_col(floori(x / CELL), floori(z / CELL))
	if leaves != 0:
		top = maxf(top, (WorldData.top_level(leaves) + 1) * CELL)
	return top


## The species read anew (a hot reload, Session.reread): what each kind looks for is
## worked out again, and the animals of a kind no longer loaded leave the world.
func reread() -> void:
	_caring = {}
	_seen = {}
	_kinds_by_land = {}
	for a in animals.duplicate():
		if not AiRules.SPECIES.has(a.kind):
			_remove(a)
	for a in housed.duplicate():
		if not AiRules.SPECIES.has(a.kind):
			housed.erase(a)
			a.coop = null
	_kin_of = -1


## The animal numbered `id`, or null.
func by_id(id: int) -> Animal:
	for a in animals:
		if a.id == id and not a.gone:
			return a
	return null


## Takes animal `a` out of the world (a fish pulled out on a line, Fishing).
func take(a: Animal) -> void:
	if not a.gone:
		_remove(a)


## Height of the water surface at a world point, in world units; -INF where the
## column's top is not open (unfrozen) water.
func water_top(x: float, z: float) -> float:
	var cx := floori(x / CELL)
	var cz := floori(z / CELL)
	if world.surface_y(cx, cz) != -1:
		return -INF
	var top := WorldData.top_level(world.water_col(cx, cz))
	return (top + world.water_top(top)) * CELL


## Where frozen water has open water under its ice, at a world point: the bottom of the
## ice (the top cell of the water frozen), in world units, where the water is two cells
## deep at least; -INF elsewhere, and where the water is not frozen.
func under_ice(x: float, z: float) -> float:
	var cx := floori(x / CELL)
	var cz := floori(z / CELL)
	if not world.frozen_at(cx, cz):
		return -INF
	var bits: int = world.water_col(cx, cz)
	if bits == 0:
		return -INF
	var top := WorldData.top_level(bits)
	if top < 1 or world.surface_y(cx, cz) != top + 1 or world.get_cell(cx, top - 1, cz) != Mat.WATER:
		return -INF
	return top * CELL


## Whether species `spec` swims under the ice of frozen water (a fish: one that swims
## and neither flies nor comes ashore).
## Whether species `spec` is about in the season of `clock` (its `seasons`; any without a clock).
static func in_season(spec: Dictionary, clock) -> bool:
	var seasons: Array = spec.get("seasons", [])
	return seasons.is_empty() or clock == null or clock.SEASON_IDS[clock.season] in seasons


static func under_ice_swimmer(spec: Dictionary) -> bool:
	return spec.swims and not spec.flies and not spec.ashore


## Whether species `spec` swims at depths of its own (see DEEPEST): a fish.
static func dives(spec: Dictionary) -> bool:
	return under_ice_swimmer(spec)


## How deep the water is at a world point, from its surface (or the bottom of its ice)
## down to its bed, in world units; 0 where there is none.
func water_room(x: float, z: float) -> float:
	var bits: int = world.water_col(floori(x / CELL), floori(z / CELL))
	if bits == 0:
		return 0.0
	var top := WorldData.top_level(bits)
	var bed := WorldData.top_level(~bits & ((1 << top) - 1))
	var surface: float = float(top) if world.frozen_at(floori(x / CELL), floori(z / CELL)) else top + world.water_top(top)
	return maxf(0.0, surface - (bed + 1)) * CELL


## Where an animal of species `spec` stands at a world point, in world units: the
## ground for a walker, DIP under the water surface for a swimmer (the ground out of
## the water for one that comes ashore), DIP under the ice for a fish in frozen water;
## 0 or below where it cannot be (water for the one, land for the other).
func _floor(spec: Dictionary, x: float, z: float) -> float:
	if placed != null and not placed.set_traps.is_empty():
		var over: Dictionary = placed.set_traps.get(Vector2i(floori(x / CELL), floori(z / CELL)), {})
		if not over.is_empty() and Placed.is_pit(over):
			# The cover of a pit is ground to it.
			return maxf((over.cell.y + 1) * CELL, ground(x, z))
	if spec.swims:
		var top := water_top(x, z)
		if top == -INF and spec.ashore:
			return _fenced(ground(x, z), x, z)
		if top == -INF and under_ice_swimmer(spec):
			top = under_ice(x, z)
		if spec.sinks > 0.0 and top > -INF:
			# It lies low, on the bed where that is nearer.
			return top - minf(spec.sinks * CELL, water_room(x, z))
		return top - DIP * CELL
	var y := ground(x, z)
	if y <= 0.0 and spec.wades > 0:
		y = shallows(x, z, spec.wades)
	return _fenced(y, x, z)


## The bed of open water no deeper than `deep` cells at a world point, in world units; 0 where it is deeper or there is none.
func shallows(x: float, z: float, deep: int) -> float:
	var top := water_top(x, z)
	if top == -INF:
		return 0.0
	var room := water_room(x, z)
	return top - room if room <= deep * CELL else 0.0


## Whether open water is at world point `at` or within `reach` world units of it.
func by_water(at: Vector3, reach: float) -> bool:
	if water_top(at.x, at.z) > -INF:
		return true
	for r in range(1, ceili(reach / CELL) + 1):
		for way: Vector2 in WATER_SIDES:
			var to := way.normalized() * minf(r * CELL, reach)
			if water_top(at.x + to.x, at.z + to.y) > -INF:
				return true
	return false


## Where a beast of species `spec` stands at a world point, in world units, 0 or below where it cannot be; far over the
## ground where a fence is (_fenced): the floor its way is looked for on (WayIn).
func walked(spec: Dictionary, x: float, z: float) -> float:
	return _floor(spec, x, z)


## As walked, for tame animal `a` come there from height `from` (_floor_for): the floor of its way home (WayHome).
func stands(a: Animal, x: float, z: float, from: float) -> float:
	return _floor_for(a, AiRules.SPECIES[a.kind], x, z, from)


## The height (world units) animal `a` comes to `to` at, walking there straight over the ground from where it is; 0 when a
## step, a wall, a fence or water is in the way.
func walks_to(a: Animal, to: Vector3) -> float:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var n := maxi(1, ceili(Vector2(to.x - a.pos.x, to.z - a.pos.z).length() / (CELL * 0.5)))
	var y := a.pos.y
	for i in range(1, n + 1):
		var at := a.pos.lerp(to, float(i) / n)
		var on := _floor_for(a, spec, at.x, at.z, y)
		if on <= 0.0 or absf(on - y) > MAX_STEP:
			return 0.0
		y = on
	return y


## As far toward `to` as animal `a` walks straight with room for its body there (has_room): a sheep by a fence does not
## stand with its head through it. Where it stands when no place on the way has the room. It stops short of a fire
## burning on the way.
func roomy(a: Animal, to: Vector3) -> Vector3:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var n := maxi(1, ceili(Vector2(to.x - a.pos.x, to.z - a.pos.z).length() / (CELL * 0.5)))
	var way: Array[Vector3] = []
	var y := a.pos.y
	for i in range(1, n + 1):
		var at := a.pos.lerp(to, float(i) / n)
		var on := _floor_for(a, spec, at.x, at.z, y)
		if on <= 0.0 or absf(on - y) > MAX_STEP or _in_flames(at, a.radius):
			break
		y = on
		way.append(Vector3(at.x, y, at.z))
	for i in range(way.size() - 1, -1, -1):
		if has_room(a, way[i]):
			return way[i]
	return a.pos


## Whether a body of `radius` at `at` stands in a fire that burns on the ground.
func _in_flames(at: Vector3, radius: float) -> bool:
	return _fires.any(func(f: Array) -> bool: return f[3] and at.distance_to(f[0]) < radius + CELL)


## Whether the body of animal `a` standing at `at` (its feet) has room on all sides, its `radius` round it: no fence, no
## wall, no edge.
func has_room(a: Animal, at: Vector3) -> bool:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	# Looked at often enough for a thin fence not to stand between two looks (FENCE_GAP to each side of one).
	var n := ceili(a.radius / (2.0 * FENCE_GAP * CELL))
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for i in range(1, n + 1):
			var off := side * a.radius * i / n
			var on := _floor_for(a, spec, at.x + off.x, at.z + off.y, at.y)
			if on <= 0.0 or absf(on - at.y) > MAX_STEP:
				return false
	return true


## Where animal `a` stands at a world point, in world units, come there from height `from`: as _floor, and for a tame
## walker also the floor under a roof or a storey over it, on its own level, where it has HEAD_ROOM (a shed, its owner's
## house); a wild one keeps out.
func _floor_for(a: Animal, spec: Dictionary, x: float, z: float, from: float) -> float:
	var y := _floor(spec, x, z)
	if a.owner < 0 or spec.swims or y - from <= MAX_STEP:
		return y
	var under := _under_roof(x, z, from)
	return y if under <= 0.0 else _fenced(under, x, z)


## The floor (world units) of the room under a roof at world point x, z on the level of one standing at height `y`; 0 for
## none: a wall there, or no HEAD_ROOM.
func _under_roof(x: float, z: float, y: float) -> float:
	var h: float = world.ground_height(x / CELL, z / CELL, floori(y / CELL + 0.01))
	if h <= 0.0 or absf(h * CELL - y) > MAX_STEP:
		return 0.0
	for up in HEAD_ROOM:
		var m: int = world.get_cell(floori(x / CELL), floori(h + 0.01) + up, floori(z / CELL))
		if m != Mat.AIR and m != Mat.LEAVES:
			return 0.0
	return h * CELL


## The floor `y` (world units) at world point x, z, or one far over it where a thing
## over a cell and a half high stands there (a fence, a gate shut, a door: Placed, WorldData.blockers),
## within FENCE_GAP cells of the point: no step goes up it, so a fence keeps the animals in
## a pen and out of a yard. Lower things (a chest, a campfire) are walked through, as before.
func _fenced(y: float, x: float, z: float) -> float:
	if world.blockers.is_empty() or y <= 0.0:
		return y
	var px := x / CELL
	var pz := z / CELL
	var cx := floori(px)
	var cz := floori(pz)
	var fx := px - cx
	var fz := pz - cz
	# Over a cell and a half high: it stands into the cell over its own (WorldData.blocker_part).
	if world.blocker_part(cx, floori(y / CELL + 0.01) + 1, cz, fx - FENCE_GAP, fx + FENCE_GAP, fz - FENCE_GAP, fz + FENCE_GAP) > 0.5:
		return y + 4.0 * CELL
	return y


## Animal `a` is caught and swallowed or carried off: gone at once, no body left.
func _take(a: Animal) -> void:
	a.taken = true
	_remove(a)


func _remove(a: Animal) -> void:
	animals.erase(a)
	_kin_of = -1
	a.gone = true
	leave_flock(a)
	gone.emit(a)


## Animal `a` keeps with no flock from now on (gone, or tamed): the first of its flock leads the rest.
func leave_flock(a: Animal) -> void:
	a.lead = null
	var next: Animal = null
	for o in animals:
		if o.lead == a and not AiRules.BORN.has(o.kind):
			# Not a young one, while there is a grown one.
			next = o
			o.lead = null
			break
	for o in animals:
		if o.lead == a:
			if next == null:
				next = o
				o.lead = null
			else:
				o.lead = next


## Whether `pos` is within `away` of any of the people (on the ground).
func _near_people(pos: Vector3, away: float) -> bool:
	for who in people:
		var d: Vector3 = who.position - pos
		if Vector2(d.x, d.z).length() < away:
			return true
	return false


## How far the wool or the milk of animal `a` has grown, 0..1: a wild one has it whole, a tame one's is as old as its last
## shearing or milking.
func wool_of(a: Animal) -> float:
	if a.owner < 0 or clock == null:
		return 1.0
	return clampf((clock.now() - a.shorn_at) / AiRules.grown_days(AiRules.SPECIES[a.kind]), 0.0, 1.0)


## What the body of animal `a` is on the ground, the data of its drop (WorldData.add_drop): its species, and when not the
## plain ones its look (`tint`) and that of its wool or its udder (`wool`, AiRules.wool_look).
func body_data(a: Animal) -> Dictionary:
	var data := {"n": 1, "body": a.kind}
	if a.tint != 0:
		data.tint = a.tint
	var wool := AiRules.wool_look(AiRules.SPECIES[a.kind], wool_of(a))
	if wool != 0:
		data.wool = wool
	return data


## How many looks animals of species `spec` have, numbered from 0 (Animal.tint): its `breeds` (the first the
## wild one's), or its `tints`; 1 for one look.
static func looks(spec: Dictionary) -> int:
	return maxi(1, maxi(spec.tints.size(), spec.get("breeds", []).size()))


## The look of a wild one of species `spec` that comes at `pos`: one of its `tints` by chance; of its `breeds` the
## first, or another by the shares its `wild_breeds` say for the land there.
func _wild_look(spec: Dictionary, pos: Vector3) -> int:
	if spec.tints.size() > 1:
		return rng.randi() % spec.tints.size()
	if spec.wild_breeds.is_empty():
		return 0
	var here := ""
	if gen != null:
		var b: int = gen.biome_of(floori(pos.x / CELL), floori(pos.z / CELL))
		here = Biomes.IDS[b] if b != Biomes.NONE else ""
	var roll := rng.randf()
	for w: Dictionary in spec.wild_breeds:
		if w.biome != "" and w.biome != here:
			continue
		roll -= w.share
		if roll < 0.0:
			return maxi(0, spec.breeds.find(w.breed))
	return 0


## A new animal of `kind` at `pos` of look `tint` (looks; -1: a wild one's, _wild_look), told by `born`.
func _add(kind: String, pos: Vector3, tint := -1) -> Animal:
	var a := _new(kind, pos, tint)
	animals.append(a)
	_kin_of = -1
	born.emit(a)
	return a


## An animal as _add makes it, not in the world yet.
func _new(kind: String, pos: Vector3, tint: int) -> Animal:
	var a := Animal.new()
	_next_id += 1
	a.id = _next_id
	a.kind = kind
	a.pos = pos
	a.target = pos
	a.hunger = rng.randf() * 0.5
	a.think = rng.randf() * 0.5
	# By its number: no draw of the seeded ones.
	a.thirst = fposmod(a.id * 0.618034, 1.0)
	a.home = pos
	a.floor_wet = AiRules.SPECIES[kind].swims
	a.radius = radius(AiRules.SPECIES[kind])
	a.health = AiRules.SPECIES[kind].health
	a.wind = stamina(AiRules.SPECIES[kind])
	a.tint = mini(tint, looks(AiRules.SPECIES[kind]) - 1) if tint >= 0 else _wild_look(AiRules.SPECIES[kind], pos)
	# Those far away take their steps in different frames.
	a.away = rng.randf() * FAR_STEP
	return a


## Tame animal `a` goes into the coop at `cell` (Yard), or flies out of sight with none (null, Companions): out of `animals`
## as one gone.
func house(a: Animal, cell: Variant) -> void:
	if a.gone:
		return
	_remove(a)
	a.coop = cell
	housed.append(a)


## Animal `a` comes out of its coop at `at` (world units), the same one as went in.
func let_out(a: Animal, at: Vector3) -> void:
	housed.erase(a)
	a.coop = null
	a.gone = false
	a.pos = at
	a.target = at
	a.vel = Vector2.ZERO
	a.state = "wander"
	a.still = false
	a.going = Vector3.INF
	a.looked = Vector3(INF, 0.0, INF)
	animals.append(a)
	_kin_of = -1
	born.emit(a)


## Marks the animals on one of the players' screens as looked at (`near`), the rest
## not: `from` has for each player [where they stand (Vector3), the way their screen's
## width lies over the ground (Vector2, unit) and half its width and height in world
## units (Vector2; see Character.view_half)]. A screen not told (zero) is a circle of
## NEAR; a screen is taken as at most NEAR each way.
func look_from(from: Array) -> void:
	# The screens unpacked once: this runs for every animal every frame.
	var near2 := NEAR * NEAR
	var n := from.size()
	var ats := PackedVector2Array()
	var rights := PackedVector2Array()
	var halves := PackedVector2Array()
	for view: Array in from:
		var at: Vector3 = view[0]
		var half: Vector2 = view[2]
		ats.append(Vector2(at.x, at.z))
		rights.append(view[1])
		# A screen not told is a circle (see below).
		halves.append(Vector2.ZERO if half == Vector2.ZERO else Vector2(minf(half.x, NEAR), minf(half.y, NEAR)))
	var edge2 := (NEAR + OUT_MARGIN) * (NEAR + OUT_MARGIN)
	for a in animals:
		var near := false
		var out := true
		var px := a.pos.x
		var pz := a.pos.z
		for i in n:
			var dx := px - ats[i].x
			var dz := pz - ats[i].y
			var half := halves[i]
			if half == Vector2.ZERO:
				var d2 := dx * dx + dz * dz
				if d2 < near2:
					near = true
					break
				if d2 < edge2:
					out = false
				continue
			var right := rights[i]
			var across := absf(dx * right.x + dz * right.y)
			var along := absf(dz * right.x - dx * right.y)
			if across < half.x and along < half.y:
				near = true
				break
			if across < half.x + OUT_MARGIN and along < half.y + OUT_MARGIN:
				out = false
		if near and not a.near:
			a.think = minf(a.think, NEAR_THINK)
		a.near = near
		a.out = out and not near


## Notes whether animal `a` limps by the health it has now.
func _see_limp(a: Animal) -> void:
	var most: int = AiRules.SPECIES[a.kind].health
	var limps := a.owner < 0 and not a.gone and most >= LIMP_LEAST and a.health > 0 and a.health * 2 <= most
	if limps != a.limps:
		a.limps = limps
		limped.emit(a)


## A body's half width on the ground, in world units, by its mass.
## Seconds of a hard run species `spec` has in it (`stamina`, else STAMINA).
static func stamina(spec: Dictionary) -> float:
	var s: float = spec.get("stamina", 0.0)
	return s if s > 0.0 else STAMINA


static func radius(spec: Dictionary) -> float:
	return clampf(0.12 * pow(spec.mass, 1.0 / 3.0), 0.05, 0.6)


static func _wester(a: Animal, b: Animal) -> bool:
	return a.pos.x < b.pos.x


## Looks up the floor of animal `a` at `at` (world units, its height unused) and keeps
## it: the level, whether it is water to swim in, and where an ashore swimmer last swam.
func _look_floor(a: Animal, spec: Dictionary, at: Vector3) -> float:
	var y := ground(at.x, at.z) if a.over_fences else _floor_for(a, spec, at.x, at.z, a.pos.y)
	a.looked = at
	a.floor_y = y
	a.floor_wet = spec.swims and (not spec.ashore or water_top(at.x, at.z) > -INF)
	if dives(spec):
		a.room = water_room(at.x, at.z)
	if spec.ashore and a.floor_wet:
		a.home = at
	return y
