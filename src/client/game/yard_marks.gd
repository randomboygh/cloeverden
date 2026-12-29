extends RefCounted
## Marks over the player's own animals of the yard (and their team's) seen near, the user's pick 2026-12-22
## (decision 251, 8А): a small bubble with what one wants (RemoteWildlife.Animal.wants: a grain, a drop, a roof
## over its head at night), an egg for a while after it laid one, a curl of wool as its fleece is whole again, a pail of
## milk as its udder is full, a heart after it was stroked, a note after it was called and comes. Over a wild one that
## begins to trust people a heart fills up from below (Bonds; decision 375). Drawn all at once
## (PixelMarks); the animals near are looked over every LOOK seconds, their marks go with them each frame.
## Owned by Props.

const PixelMarks := preload("res://src/client/game/pixel_marks.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const PX := PixelMarks.PX
## How far from the player (world units over the ground) an animal is marked, and the most marks at once (the
## nearest first).
const REACH := 10.0 * WorldData.CELL
const MOST := 32
## Seconds between looks over the animals.
const LOOK := 0.3
## Seconds a heart shows after a stroke, an egg after one was laid, wool (milk) after it has grown and a note after a call.
const HEART_TIME := 3.0
const EGG_TIME := 8.0
const WOOL_TIME := 8.0
const NOTE_TIME := 2.5
## How far from the player (world units) an animal that answers a call is marked: as far as the screen shows.
const CALL_REACH := 26.0 * WorldData.CELL
## What an animal gives fell from this many tenths grown to no more than that many: it laid (Yard.shown).
const RIPE := 7
const BARE := 2
## As many tenths grown is a whole fleece, a full udder.
const WHOLE := 10
## Pixels between the top of the body and the bubble's tail.
const OVER := 1
## How bright the marks are in the dead of night (1 by day): paper white, they would glare in the dark.
const NIGHT_GLOW := 0.86

## The frames, by what they say (RemoteWildlife.Animal.wants, "egg", "wool", "milk", "heart", "note"; "trust1".."trust4", so many
## rows of the heart full).
const KINDS := ["food", "water", "roof", "egg", "wool", "milk", "heart", "note", "heal", "trust1", "trust2", "trust3", "trust4"]
## What stands in the bubble, 5×5 (the look the user approved 2026-12-22).
const SIGNS := {
	"food": [
		"..g..",
		".gGg.",
		"..g..",
		".gGg.",
		"..G..",
	],
	"water": [
		"..b..",
		".bbb.",
		"bBbbb",
		"bBbbb",
		".bbb.",
	],
	"roof": [
		"..G..",
		".GgG.",
		"GgggG",
		".F.F.",
		".F.F.",
	],
	"egg": [
		"..E..",
		".EEF.",
		".EEF.",
		".EEF.",
		"..F..",
	],
	"wool": [
		".cCC.",
		"CcCcC",
		"cCcCD",
		"CcCDD",
		".CDD.",
	],
	"milk": [
		".PPP.",
		"PmmmP",
		"pPPPp",
		"pPpPp",
		".pPp.",
	],
	"heart": [
		".r.r.",
		"rRrrr",
		"rrrrr",
		".rrr.",
		"..r..",
	],
	"note": [
		"..nN.",
		"..n.N",
		"..n..",
		"nnn..",
		"nnn..",
	],
	"heal": [
		"..r..",
		"..r..",
		"rrRrr",
		"..r..",
		"..r..",
	],
}
## The rows of the heart.
const HEART_ROWS := 5
const INKS := {
	"K": Color("#2a1c14"), "W": Color("#fbf3dc"), "g": Color("#e0a030"), "G": Color("#a86a1c"), "b": Color("#3f86c8"),
	"B": Color("#8cc4ee"), "r": Color("#d63a3a"), "R": Color("#f58a7a"), "E": Color("#e9b98a"), "F": Color("#c98f60"),
	"n": Color("#5b4a9e"), "N": Color("#8f7fd0"), "c": Color("#e6d9b8"), "C": Color("#b39c74"), "D": Color("#7d6a4c"),
	"x": Color("#c9b596"), "m": Color("#ffffff"), "p": Color("#b07a48"), "P": Color("#7c5030"),
}

var game
## The animals marked now: [animal, the frame of its mark (KINDS)].
var marks: Array = []
## The marks shown for a while, by the animal's id: [kind, till when (_time)]; and how each animal was last told:
## [what it gives, whether it was stroked, whether it stays].
var _shown := {}
var _was := {}
var _look_at := 0.0
var _time := 0.0
var _drawn: PixelMarks
static var _shape: ImageTexture


func _init(g) -> void:
	game = g


## The animals of `wildlife` (RemoteWildlife) are watched for an egg laid, a fleece grown, milk come in, a stroke and a call.
func watch(wildlife) -> void:
	for a in wildlife.animals:
		_was[a.id] = [a.gives, a.stroked, a.waits]
	wildlife.tended.connect(_on_tended)
	wildlife.gone.connect(_on_gone)


## How animal `a` is kept was told anew: stroked just now, called, its egg is laid or its wool (its milk) has grown.
func _on_tended(a) -> void:
	var was: Array = _was.get(a.id, [])
	_was[a.id] = [a.gives, a.stroked, a.waits]
	if was.is_empty():
		return
	if a.stroked and not was[1]:
		_shown[a.id] = ["heart", _time + HEART_TIME]
		if game.creatures != null:
			game.creatures.pet(a)
		var purrs: String = AiRules.SPECIES[a.kind].get("purrs", "")
		if purrs != "" and game.sound != null:
			game.sound.play(purrs, a.pos, 1.0, 1.0, "Nature")
		_look_at = 0.0
	elif was[2] and not a.waits:
		_shown[a.id] = ["note", _time + NOTE_TIME]
		_look_at = 0.0
	elif was[0] >= RIPE and a.gives >= 0 and a.gives <= BARE and AiRules.SPECIES[a.kind].lays != "":
		_shown[a.id] = ["egg", _time + EGG_TIME]
		_look_at = 0.0
	elif was[0] >= 0 and was[0] < WHOLE and a.gives >= WHOLE and AiRules.grown(AiRules.SPECIES[a.kind]) != "":
		_shown[a.id] = ["wool" if AiRules.SPECIES[a.kind].wool != "" else "milk", _time + WOOL_TIME]
		_look_at = 0.0
	elif a.gives < WHOLE and _shown.get(a.id, [""])[0] in ["wool", "milk"]:
		# Shorn or milked while the sign was over it.
		_shown.erase(a.id)
		_look_at = 0.0


func _on_gone(a) -> void:
	_shown.erase(a.id)
	_was.erase(a.id)


## Each frame: the animals near looked over now and then, the marks drawn over them where they are.
func update(delta: float) -> void:
	if game.wildlife == null or game.creatures == null or game.land == null:
		return
	_time += delta
	if _time >= _look_at:
		_look_at = _time + LOOK
		look(game.wildlife.animals, game.player.position)
	if marks.is_empty() and _drawn == null:
		return
	if _drawn == null:
		_drawn = PixelMarks.new(game, shape(), KINDS.size())
	var list := []
	var glow := lerpf(NIGHT_GLOW, 1.0, game.clock.daylight())
	for m: Array in marks:
		var a = m[0]
		if a.gone:
			continue
		var high: float = game.creatures.looks[a.kind].body.y + (OVER + _shape.get_height() * 0.5) * PX
		high += PixelMarks.bob(_time, fposmod(a.id * 0.37, 1.0))
		list.append([PixelView.snap(a.pos + Vector3(0.0, a.lift, 0.0)), m[1], glow, high])
	_drawn.draw(list)


## The player's own of `animals` and the wild ones being tamed within REACH of world point `me` with something to say, the nearest first.
func look(animals: Array, me: Vector3) -> void:
	var found := []
	for a in animals:
		if a.gone or a.owner < 0 and a.trust <= 0.0:
			continue
		var d := Vector2(a.pos.x - me.x, a.pos.z - me.z).length_squared()
		if d > CALL_REACH * CALL_REACH or a.owner >= 0 and not game.land.mine(a.owner):
			continue
		var word := says(a)
		if d > REACH * REACH and word != "note":
			continue
		var frame := KINDS.find(word)
		if frame >= 0:
			found.append([d, a, frame])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	marks = found.slice(0, MOST).map(func(f: Array) -> Array: return [f[1], f[2]])


## What the mark over animal `a` says now (one of KINDS): what just came about first, then what it wants; "" nothing.
func says(a) -> String:
	if a.owner < 0:
		return "trust%d" % clampi(ceili(a.trust * HEART_ROWS), 1, HEART_ROWS - 1)
	var now: Array = _shown.get(a.id, [])
	if not now.is_empty():
		if _time < now[1]:
			return now[0]
		_shown.erase(a.id)
	return a.wants


## The pictures of KINDS side by side, each sign in its bubble, made once.
static func shape() -> ImageTexture:
	if _shape == null:
		_shape = PixelMarks.texture_of(KINDS.map(func(k: String) -> Array: return _bubble(_sign(k))), INKS)
	return _shape


## The sign `kind` of KINDS: one of SIGNS, or the heart full in as many of its rows, from below, as its number says.
static func _sign(kind: String) -> Array:
	if SIGNS.has(kind):
		return SIGNS[kind]
	var out: Array = SIGNS.heart.duplicate()
	for y in HEART_ROWS - kind.right(1).to_int():
		out[y] = out[y].replace("R", "x").replace("r", "x")
	return out


## A bubble round `sign`, its tail down: 14×12 pixels, even so that its pixels fall on the screen's (PixelView.snap),
## clear at its sides so that no other frame shows there.
static func _bubble(sign: Array) -> Array:
	var rows := ["..KKKKKKK..", ".KWWWWWWWK."]
	for r: String in sign:
		rows.append("KWW" + r.replace(".", "W") + "WWK")
	rows += [".KWWWWWWWK.", "..KKKWKKK..", "....KWK....", ".....K.....", "..........."]
	return rows.map(func(r: String) -> String: return "." + r + "..")
