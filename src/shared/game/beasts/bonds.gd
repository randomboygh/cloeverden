extends RefCounted
## What binds a tame animal to its owner (decision 375, backlog 2ав line 6): its trust, its name and its nature, and
## whose young it is. Only rules on the animal itself (Wildlife.Animal, on the client RemoteWildlife.Animal): who calls
## them tells the players (Yard.tell).
##
## A wild one that eats from a hand comes to trust the one who feeds it (Animal.trust, 0..1): a feeding gives its share of
## the species' `tame_feeds`, and one who stands or steps quietly within CALM_NEAR of it with no weapon in hand gives a
## little every second, up to CALM_MOST of the whole. The more it trusts, the nearer it lets them (wary). Running near it
## or a weapon in hand take some away, a blow all of it. At the whole it is tame (ActionsTame).
##
## A tame one begins anew, as one of STEPS: its trust grows over the days it is well kept while one of its owner's team is
## in the world (live), faster stroked, a little by a treat out of the hand once in TREAT_DAYS, and goes down by hunger
## and by its owner's blows; it never goes wild again. From TRUSTS it hears the whistle from farther (hears), from FRIEND
## it gives a little faster (gives) and gallops a little longer (wind).
##
## Its name is given as it is tamed or born, one of NAMES by its species' `sex` that no other of its owner's has: a key,
## which each player reads in their own language; its owner's team may write another (clean_name). Its nature (Natures) is
## given then too; a young one has its mother's or its father's INHERITS of the time, and keeps their names.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Natures := preload("res://src/shared/content/natures.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## A person this near a wild one (world units over the ground) calms it or frightens it; the seconds of calm that would
## make up the whole trust, the most of it calm gives, and the seconds of running or of a weapon that would undo it all.
const CALM_NEAR := 3.0
const CALM_TIME := 120.0
const CALM_MOST := 0.5
const FRIGHT_TIME := 60.0
## The share of its fear of people a wild one of whole trust has lost.
const TAMER := 0.7
## The share of the trust at which a wild one is tame (the feedings add up to the whole but for the rounding).
const WHOLE := 0.999

## The steps of a tame one's trust, from what share of it each begins.
const STEPS: Array[float] = [0.0, 0.15, 0.45, 1.0]
const TAME := 0
const TRUSTS := 1
const FRIEND := 2
const CLOSE := 3
## The trust a day of good keeping gives, how many times more to one stroked lately, what a treat out of the hand gives,
## once in how many days; what a day of hunger and a blow of its owner's take.
const DAY := 0.04
const STROKED := 1.5
const TREAT := 0.02
const TREAT_DAYS := 0.5
const HUNGER := 0.1
const BLOW := 0.2
## How many times farther one that trusts hears the whistle; how much faster a friend gives and longer it gallops.
const HEARS := 1.5
const GIVES := 1.1
const WIND := 1.2

## The share of the young with a parent's nature.
const INHERITS := 0.5
## The most letters of a name a player writes.
const NAME_MOST := 16
## Letters that part the fields of an animal's text (to_text) or make a key of a name: none is left in one.
const PARTS := "|"
## The names given: for a female, for a male and for any.
const NAMES := {
	"female": ["[animal_name.daisy]", "[animal_name.dawn]", "[animal_name.brownie]", "[animal_name.midnight]",
		"[animal_name.honey]", "[animal_name.swallow]", "[animal_name.rowan]", "[animal_name.speckle]",
		"[animal_name.starlet]", "[animal_name.cranberry]", "[animal_name.snowflake]", "[animal_name.birch]",
		"[animal_name.cherry]", "[animal_name.raspberry]", "[animal_name.freckle]", "[animal_name.clever]",
		"[animal_name.blueberry]", "[animal_name.mint]", "[animal_name.hazel]", "[animal_name.blanche]"],
	"male": ["[animal_name.rowdy]", "[animal_name.count]", "[animal_name.eagle]", "[animal_name.thunder]",
		"[animal_name.ginger]", "[animal_name.foggy]", "[animal_name.oakley]", "[animal_name.breeze]",
		"[animal_name.captain]", "[animal_name.baron]", "[animal_name.smokey]", "[animal_name.cedar]",
		"[animal_name.frost]", "[animal_name.titan]", "[animal_name.garnet]", "[animal_name.falcon]",
		"[animal_name.sunny]", "[animal_name.cookie]", "[animal_name.zippy]", "[animal_name.prince]"],
	"": ["[animal_name.button]", "[animal_name.spark]", "[animal_name.fluff]", "[animal_name.comet]",
		"[animal_name.turnip]", "[animal_name.bead]", "[animal_name.cloud]", "[animal_name.crumb]",
		"[animal_name.droplet]", "[animal_name.pinecone]", "[animal_name.needle]", "[animal_name.sunshine]",
		"[animal_name.pea]", "[animal_name.dandelion]", "[animal_name.acorn]", "[animal_name.ember]",
		"[animal_name.nutmeg]", "[animal_name.cornflower]", "[animal_name.moth]", "[animal_name.amber]"],
}


# --- A wild one -------------------------------------------------------------------------------

## Whether wild animal `a` is one that may be tamed by hand.
static func tameable(a) -> bool:
	return a.owner < 0 and not AiRules.BORN.has(a.kind) and not AiRules.SPECIES[a.kind].tame_food.is_empty()


## Wild animal `a` ate from a hand: true when it is tame by that.
static func fed(a) -> bool:
	a.trust = minf(1.0, a.trust + 1.0 / float(AiRules.SPECIES[a.kind].tame_feeds))
	return a.trust >= WHOLE


## `seconds` of the people `people` round wild animal `a` (see the top).
static func meets(a, people: Array, seconds: float) -> void:
	for who in people:
		if Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z).length() > CALM_NEAR + a.radius \
				or absf(who.position.y - a.pos.y) > CALM_NEAR or not who.has_method("quiet") or who.is_dead():
			continue
		if not who.quiet() or not Tools.weapon(who.held()).is_empty():
			a.trust = maxf(0.0, a.trust - seconds / FRIGHT_TIME)
		elif a.hurt <= 0.0 and a.calmed < CALM_MOST:
			var more := minf(seconds / CALM_TIME, CALM_MOST - a.calmed)
			a.calmed += more
			# The last of it is given by a feeding, never by standing there.
			a.trust = maxf(a.trust, minf(WHOLE - 0.01, a.trust + more))


## The share of its usual fear of people animal `a` has.
static func wary(a) -> float:
	return 1.0 - TAMER * a.trust


## Animal `a` was struck by a player: a wild one trusts no one any more, a tame one less.
static func struck(a) -> void:
	a.trust = maxf(0.0, a.trust - BLOW) if a.owner >= 0 else 0.0
	a.calmed = 0.0


# --- A tame one -------------------------------------------------------------------------------

## The step (STEPS) of trust `trust`.
static func step_of(trust: float) -> int:
	for i in range(STEPS.size() - 1, 0, -1):
		if trust >= STEPS[i] - 0.001:
			return i
	return 0


## Tame animal `a` lived `days` days, kept at `pace` (Yard.pace_of: 0 hungry or thirsty), stroked lately or not.
static func live(a, days: float, pace: float, stroked: bool) -> void:
	if pace > 0.0:
		a.trust += days * DAY * (STROKED if stroked else 1.0) * Natures.share(a.nature, "trust")
	elif a.food <= 0.0:
		a.trust -= days * HUNGER
	a.trust = clampf(a.trust, 0.0, 1.0)


## Tame animal `a` ate out of a hand at `now` (days of the clock).
static func treat(a, now: float) -> void:
	if now - a.treat_at >= TREAT_DAYS:
		a.treat_at = now
		a.trust = minf(1.0, a.trust + TREAT * Natures.share(a.nature, "trust"))


## How far (cells) tame animal `a` hears the whistle.
static func hears(a) -> float:
	return float(AiRules.SPECIES[a.kind].whistle_reach) * (HEARS if step_of(a.trust) >= TRUSTS else 1.0)


## How many times faster than usual what tame animal `a` gives grows, by its trust and its nature.
static func gives(a) -> float:
	return (GIVES if step_of(a.trust) >= FRIEND else 1.0) * Natures.share(a.nature, "gives")


## How many times longer than usual ridden animal `a` gallops.
static func wind(a) -> float:
	return (WIND if step_of(a.trust) >= FRIEND else 1.0) * Natures.share(a.nature, "wind")


# --- Names, natures and kin --------------------------------------------------------------------------

## Animal `a` is tame from `now` (days of the clock) on: its trust begins at `trust`, it gets a nature and a name, none of
## those its owner's others among `all` have. What it has already it keeps.
static func begin(a, now: float, all: Array, trust := 0.0) -> void:
	a.trust = trust
	a.since_day = floori(now)
	a.treat_at = now
	if a.nature == "":
		a.nature = any_nature()
	if a.name == "":
		a.name = new_name(a, all)


## Young animal `a` is born at `now` to `mother` and `father` (null: not known): theirs is its nature by chance, and it
## trusts those it is born to.
static func born(a, mother, father, now: float, all: Array) -> void:
	if Dice.unit() < INHERITS:
		a.nature = mother.nature if father == null or Dice.unit() < 0.5 else father.nature
	begin(a, now, all, STEPS[TRUSTS])
	a.born = true
	a.mother = mother.name
	a.father = father.name if father != null else ""


## Animal `a`, grown up out of `young`, is the same one.
static func grown(a, young) -> void:
	for field: String in ["trust", "since_day", "treat_at", "nature", "name", "born", "mother", "father"]:
		a.set(field, young.get(field))


static func any_nature() -> String:
	return "" if Natures.ALL.is_empty() else Natures.ALL[Dice.below(Natures.ALL.size())].id


## A name for animal `a` that no other of its owner's among `all` has, nor itself; any of its names once all are taken.
static func new_name(a, all: Array) -> String:
	var names: Array = NAMES[AiRules.SPECIES[a.kind].get("sex", "")]
	var free := names.duplicate()
	free.erase(a.name)
	for o in all:
		if o.owner == a.owner and o != a:
			free.erase(o.name)
	return free[Dice.below(free.size())] if not free.is_empty() else names[Dice.below(names.size())]


## Name `text` as a player wrote it, made safe (Protocol.clean_text): no key and nothing that parts the fields of a text.
static func clean_name(text: String) -> String:
	for c in ["[", "]", PARTS, ";"]:
		text = text.replace(c, "")
	return Protocol.clean_text(text, NAME_MOST).strip_edges()


## Name `v` out of a save, a bag or the net: one of those given, else as a player may write it.
static func known_name(v: Variant) -> String:
	if not v is String:
		return ""
	for names: Array in NAMES.values():
		if v in names:
			return v
	return clean_name(v)


## What the players call animal `a`: its name, or its kind while it has none.
static func called(a) -> String:
	return a.name if a.name != "" else AiRules.SPECIES[a.kind].title


# --- Told, saved and carried ----------------------------------------------------------------------------

## How the bond of animal `a` is shown (in Yard.shown): [its trust in hundredths, its nature, its name, the day it is
## with its owner from (-1 not known), whether it was born to them, its mother's and its father's name].
static func shown(a) -> Array:
	return [floori(a.trust * 100.0 + 0.01), a.nature, a.name, a.since_day, a.born, a.mother, a.father]


## Takes what `shown` told (from the net) onto animal `a`; false when it is not that.
static func take(a, told: Array) -> bool:
	if told.size() != 7 or not (told[0] is int) or not (told[1] is String) or not (told[2] is String) or not (told[3] is int) \
			or not (told[4] is bool) or not (told[5] is String) or not (told[6] is String):
		return false
	a.trust = clampi(told[0], 0, 100) / 100.0
	a.nature = told[1] if Natures.BY_ID.has(told[1]) else ""
	a.name = known_name(told[2])
	a.since_day = maxi(told[3], -1)
	a.born = told[4]
	a.mother = known_name(told[5])
	a.father = known_name(told[6])
	return true


## The bond of tame animal `a` as plain data for a save.
static func to_data(a) -> Dictionary:
	var out := {"trust": snappedf(a.trust, 0.0001), "nature": a.nature, "name": a.name, "since": a.since_day}
	if a.born:
		out.born = 1
	if a.mother != "":
		out.mother = a.mother
	if a.father != "":
		out.father = a.father
	return out


## Animal `a` of a save is bound as `data` says (to_data); one of a save from before the bonds, tame for long, trusts its
## owner and gets a name and a nature now.
static func from_data(a, data: Variant, now: float, all: Array) -> void:
	var t: Dictionary = data if data is Dictionary else {}
	a.nature = str(t.get("nature", ""))
	if not Natures.BY_ID.has(a.nature):
		a.nature = ""
	a.name = known_name(t.get("name", ""))
	begin(a, now, all, clampf(float(t.get("trust", STEPS[TRUSTS])), 0.0, 1.0))
	a.since_day = maxi(-1, int(t.get("since", -1)))
	a.born = int(t.get("born", 0)) != 0
	a.mother = known_name(t.get("mother", ""))
	a.father = known_name(t.get("father", ""))


## The bond of animal `a` in a line, as it is carried in the bag (ActionsTame.carried).
static func to_text(a) -> String:
	return PARTS.join([a.owner, "%.4f" % a.trust, a.since_day, int(a.born), a.nature, a.name, a.mother, a.father])


## Animal `a` let out of the bag at `now` by its owner is bound as `text` says (to_text), "" for one that was wild. One
## that was another's begins with its new owner anew: it keeps its name, its nature and its kin.
static func from_text(a, text: String, now: float, all: Array) -> void:
	var t := text.split(PARTS)
	if t.size() != 8:
		begin(a, now, all)
		return
	a.nature = t[4] if Natures.BY_ID.has(t[4]) else ""
	a.name = known_name(t[5])
	a.mother = known_name(t[6])
	a.father = known_name(t[7])
	var same: bool = t[0].is_valid_int() and t[0].to_int() == a.owner
	begin(a, now, all, clampf(t[1].to_float(), 0.0, 1.0) if same else 0.0)
	if same:
		a.since_day = maxi(-1, t[2].to_int())
		a.born = t[3] == "1"
