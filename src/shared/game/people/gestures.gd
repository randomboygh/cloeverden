extends RefCounted
## Gestures (decision 183): a player waves, nods, shakes, points, beckons, bows, claps,
## sits down where they stand or whistles, and those near see their figure do it, an icon of it over
## their head for ICON_TIME seconds. A gesture is asked for by name (Protocol.GESTURE),
## kept on the one who made it (`gesture`, until `gesture_until`) and told to the others
## in their PEOPLE entry while it lasts (now); it stops when they move, swim or work, or
## after its `time` (0: until then, sitting). Each is
## {"name", "title" (the wheel's words), "anim" (the figure's animation, player.yaml),
## "time" (seconds), "icon" (false: none over the head,
## the pose says it: sitting), "moves" (true: it goes on while the body walks, the walk drawn and the
## icon shown), "sound" (heard by those near as it begins), "calls" (true: it calls the player's
## own animals, ActionsTame.whistle)}.

const Items := preload("res://src/shared/content/items.gd")

const LIST: Array[Dictionary] = [
	{"name": "wave", "title": "[wave]", "anim": "wave", "time": 3.0},
	{"name": "yes", "title": "[yes]", "anim": "nod", "time": 2.0},
	{"name": "no", "title": "[no]", "anim": "shake", "time": 2.0},
	{"name": "point", "title": "[point]", "anim": "point", "time": 3.0},
	{"name": "beckon", "title": "[come_here]", "anim": "beckon", "time": 3.0},
	{"name": "bow", "title": "[bow_down]", "anim": "bow", "time": 2.6},
	{"name": "clap", "title": "[clap]", "anim": "clap", "time": 3.0},
	{"name": "sit", "title": "[sit]", "anim": "sit", "time": 0.0, "icon": false},
	{"name": "whistle", "title": "[whistle]", "anim": "whistle", "time": 2.0, "moves": true, "sound": "whistle", "calls": true},
]
## The dances (queue 2аг item 7): danced where one stands until one moves, in time with the melody played near (each client
## times them by the melody's start on the server's clock, Instruments.dance_beat, so everyone sees the same step). Asked
## for by name as the wheel's gestures are, but not in LIST. One dancing in the cold feels it less (`dancing`, Character._warm).
const DANCES: Array[Dictionary] = [
	{"name": "dance_step", "title": "[dance_step]", "anim": "dance_step", "time": 0.0, "icon": false, "dance": true},
	{"name": "dance_squat", "title": "[dance_squat]", "anim": "dance_squat", "time": 0.0, "icon": false, "dance": true},
	{"name": "dance_spin", "title": "[dance_spin]", "anim": "dance_spin", "time": 0.0, "icon": false, "dance": true},
	{"name": "dance_sway", "title": "[dance_sway]", "anim": "dance_sway", "time": 0.0, "icon": false, "dance": true},
]
## The wheel's button that opens the dances (GestureWheel); no gesture itself: make refuses it.
const DANCE := {"name": "dance", "title": "[dance]", "opens": true}
## A sneeze (a cold's `sneeze`, Character._sneezes): made by the server, never asked for (not
## in LIST, so make refuses it); it goes on while the body walks (`moves`: the figure walks on,
## the icon shows), with its icon over the head.
const SNEEZE := {"name": "sneeze", "title": "", "anim": "sneeze", "time": 1.5, "moves": true}
## A bird call blown (an item of the hand in use with `bird_call`): asked for by its name as the wheel's are, but no one makes it
## without such a thing in the hand; its sound is the item's (`sound_of`), and a flock that hears it comes down
## (`lures`, WildlifeFlight.call_flock).
const BIRD_CALL := {"name": "bird_call", "title": "", "anim": "blow", "time": 2.0, "icon": false, "moves": true, "lures": true}
## A thought: the walk by itself to a point far off looks for its way (the client's MarkerWalk), and those near see a cloud
## over the head (Player.think). Nothing of the body's: no animation, no icon, it goes on while the body walks, and gives way
## to every other gesture. Asked for by the game of the one who walks, told again while the way is looked for; no button of
## the wheel (not in LIST). Its time is a little under a round of the cloud, so that one told once is seen once.
const THINK := {"name": "think", "title": "", "anim": "", "time": 1.0, "icon": false, "moves": true}
## A bow for another's work, a heart over the head (Thanks): made by the server as a thanks is said, never asked for.
const THANKS := {"name": "thanks", "title": "", "anim": "bow", "time": 2.6}
## Seconds the icon of a gesture shows over the head.
const ICON_TIME := 2.5


## The gesture named `name`, {} for none. A name starting "play_" is the pose of an
## instrument played (Music): its item's `anim`, until the music stops, no icon.
static func of(name: String) -> Dictionary:
	for g: Dictionary in LIST:
		if g.name == name:
			return g
	for g: Dictionary in DANCES + [SNEEZE, BIRD_CALL, THINK, THANKS]:
		if g.name == name:
			return g
	if name.begins_with("play_"):
		return {"name": name, "title": "", "anim": name, "time": 0.0, "icon": false}
	return {}


## Whether `who` dances at `now`.
static func dancing(who, now: float) -> bool:
	return of(now_of(who, now)).get("dance", false)


## `who` (a Character) makes gesture `name` at `now` (seconds): "" stops the one going.
## False for a name that is none.
static func make(who, name: String, now: float) -> bool:
	if name == "":
		who.gesture = ""
		return true
	if name == THINK.name:
		return _of_itself(who, THINK, now)
	var g := of(name)
	if g.is_empty() or not g in LIST and not g in DANCES and not (g.get("lures", false) and bird_call_of(who) > 0):
		return false
	who.gesture = name
	who.gesture_until = now + g.time if g.time > 0.0 else INF
	return true


## How far off (cells) a flock hears the bird call in the hand in use of `who`; 0 with none in it.
static func bird_call_of(who) -> int:
	return int(Items.get_item(who.held()).get("bird_call", 0))


## The sound gesture `name` begins with, "" for none; a bird call's is that of the item `held`.
static func sound_of(name: String, held := "") -> String:
	return Items.get_item(held).get("bird_call_sound", "") if name == BIRD_CALL.name else of(name).get("sound", "")


## `who` (a Character) sneezes at `now` (SNEEZE); false when it cannot (_of_itself).
static func sneeze(who, now: float) -> bool:
	return _of_itself(who, SNEEZE, now)


## `who` bows with a heart over the head at `now` (THANKS); false when it cannot (_of_itself).
static func thank(who, now: float) -> bool:
	return _of_itself(who, THANKS, now)


## `who` does `g` of itself at `now` (a sneeze, a thought), unless asleep, swimming or making another
## gesture (sitting by the fire is not broken off; a thought is); false then.
static func _of_itself(who, g: Dictionary, now: float) -> bool:
	var body = who.get("body")
	if not now_of(who, now) in ["", THINK.name] or who.vitals.asleep or body != null and body.swimming:
		return false
	who.gesture = g.name
	who.gesture_until = now + g.time
	return true


## The gesture `who` is making at `now`, "" for none: none once they move (but for one that `moves`: a whistle, a
## sneeze, a thought), swim, ride, sleep or work, or its time is up (and then it is over).
static func now_of(who, now: float) -> String:
	if who.gesture == "":
		return ""
	var body = who.get("body")
	var walks: bool = who.moving() and not of(who.gesture).get("moves", false)
	if now >= who.gesture_until or walks or who.riding != "" or body != null and body.swimming \
			or who.vitals.asleep:
		who.gesture = ""
	return who.gesture
