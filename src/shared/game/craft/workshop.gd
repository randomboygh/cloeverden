extends RefCounted
## Crafting for one character (plan/design/crafting.md): the recipes they know
## (Knowledge: learned as their materials come into the bag), the queue of things being
## made (CraftQueue: materials are taken when a job is queued, a cancel gives them
## back), worked on while the job's station stands near (Placed.stations_near; by hand
## anywhere) and its tools are in the bag, and what is made, with the
## by-products that come (Crafting.outputs), going into the bag or, when it is full, into
## a chest near, and only with no room there on the ground (_receive). Also tool wear, by
## swings in the world and by the `wear` of a recipe made
## (on only with the playtest switch until the difficulty presets come: decision 105),
## and repair at a station that `repairs` (a workbench). A queue goes on while its character is out
## of the world: what it would have made is made up for when they come back (AwayWork). `who` is the character (see
## WorldActions); on the client the window is the craft tab of the bag (InventoryWindow).

const Crafting := preload("res://src/shared/content/crafting.gd")
const CraftQueue := preload("res://src/shared/game/craft/craft_queue.gd")
const CraftPlan := preload("res://src/shared/game/craft/craft_plan.gd")
const Knowledge := preload("res://src/shared/game/player/knowledge.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const AwayWork := preload("res://src/shared/game/player/away_work.gd")

## What start does about the parts a recipe lacks: nothing; queue them before it (the
## switch «Делать вместе с заготовками»); queue only them (the craft tab's «>|»).
const PARTS_NONE := 0
const PARTS_WITH := 1
const PARTS_ONLY := 2

## How far from the character a station works, in world units (as far as a placed
## thing is used, see Gathering.REACH).
const REACH := 4.0
## How far from the character a chest's things are crafted from, in world units (Stock.REACH).
const CHEST_REACH := Stock.REACH

signal changed
## Recipe `recipe` was made and what it makes put into the bag (or a chest near, _receive), while the character was out of the
## world too (catching_up), or lies ready in the station it was laid into (StationLoads.reward: once for each slot done).
signal made(recipe: Dictionary)
## The materials of recipe `recipe` were laid into a station, to turn there into what it makes (StationLoads).
signal left(recipe: Dictionary)
## Thing `id` came out beside what a recipe makes (its `also`): a pearl in a mussel.
signal beside(id: String)

var who
## The placed things (Placed), for the stations near.
var placed
## The rules of play (Rules): `tool_wear` turns tool wear on, `instant_craft` makes a
## job take no time, `free_items` lets give_free give any recipe's thing.
var rules
var queue := CraftQueue.new()
var knowledge := Knowledge.new()
## The skill and level whose rise is teaching recipes now ([] for the bag's), for the line.
var _skill := []
## The crafter is dying: nothing of theirs goes into the chests near (_on_dying).
var _dying := false
## The queue stands still while paused (the pause button of the craft tab); an empty
## queue is never paused.
var paused := false:
	set(v):
		paused = v
		changed.emit()
## The second the world had run (Clock.ran) when the queue was last worked on, saved with it: how long the
## character was out of the world is told by it. -1 when not known: a save of before, a queue of another world.
var up_to := -1.0
## The queue catching up with the world its character comes back to; null when it has.
var _away: AwayWork = null


func _init(by, things, with_rules) -> void:
	who = by
	placed = things
	rules = with_rules
	# Methods, not lambdas: a lambda would keep the workshop, and the world through
	# `placed`, alive by its own signals after the scene is gone.
	who.inventory.changed.connect(_on_bag_changed)
	knowledge.learned_all.connect(_on_learned)
	var sk = who.get("skills")
	if sk != null:
		knowledge.skills = sk
		sk.leveled.connect(_on_leveled)
	queue.changed.connect(_on_queue_changed)
	if who.has_signal("dying"):
		who.dying.connect(_on_dying)


## The crafter dies: the queue is cancelled, its materials go back into the bag and so
## into the death sack (what does not fit lies beside it, never in a chest near), not a
## death-proof stash (2026-12-03 audit GAME-105).
func _on_dying() -> void:
	_dying = true
	cancel_all()
	_dying = false


func _on_bag_changed() -> void:
	knowledge.look_at(who.inventory)
	_name_finds()


## The fine finds in the bag that nobody has found yet (Specimens: they lay on the ground, in a found chest, in a mussel) are
## the character's from now on: they take their name, and the book keeps the largest of a kind.
func _name_finds() -> void:
	for s in who.inventory.slots:
		var text := Inventory.text_of(s)
		if text != "" and Specimens.unnamed(s[0], text):
			var n := Specimens.size_in(s[0], text)
			s[5] = Specimens.text_of(n, Marks.name_of(who))
			# (Whoever has no name to give is told of it while it is the largest they had, not at every change of the bag.)
			if s[5] != text or n > int(knowledge.records.get(s[0], 0)):
				knowledge.note("records", s[0], str(n))


## A skill rose a level: the recipes it opens are learned (decision 202), told with the
## skill's name.
func _on_leveled(id: String, level: int) -> void:
	_skill = [id, level]
	knowledge.learn()
	_skill = []


## One line for what one look at the bag taught, however much: a cord teaches a dozen
## recipes, and a line each would fill the screen and cost a frame.
func _on_learned(ids: PackedStringArray) -> void:
	who.say(learned_line(ids, _skill))
	changed.emit()


## "Новый рецепт: X", or for more "Новые рецепты: X, Y и ещё N"; opened by a skill's new
## level (`skill` [id, level]), "Ремесло, уровень 4: новый рецепт X" and so on.
static func learned_line(ids: PackedStringArray, skill := []) -> String:
	var a: String = Crafting.get_recipe(ids[0]).title
	var b: String = Crafting.get_recipe(ids[1]).title if ids.size() > 1 else ""
	if not skill.is_empty():
		var by: String = Skills.BY_ID[skill[0]].title
		if ids.size() == 1:
			return Lang.line("[skill_new_recipe]", [by, skill[1], a])
		if ids.size() == 2:
			return Lang.line("[skill_new_recipes]", [by, skill[1], a, b])
		return Lang.line("[skill_new_recipes_and_more]", [by, skill[1], a, b, ids.size() - 2])
	if ids.size() == 1:
		return Lang.line("[new_recipe]", [a])
	if ids.size() == 2:
		return Lang.line("[new_recipes]", [a, b])
	return Lang.line("[new_recipes_and_more]", [a, b, ids.size() - 2])


func _on_queue_changed() -> void:
	changed.emit()


## Notes what the bag holds now and what the skills open (after a save is loaded: its skills come after its knowledge,
## and their levels may cost less than when it was saved) without announcing it, and whether the world ran on while the
## character was out of it: the queue then catches up (update).
func settle() -> void:
	knowledge.look_at(who.inventory, false)
	knowledge.learn(false)
	var clock = who.get("clock")
	if clock != null and up_to >= 0.0 and clock.ran - up_to >= AwayWork.LEAST and not paused and not queue.jobs.is_empty():
		_away = AwayWork.new(queue.serial)


## The queue as the save keeps it: its jobs (CraftQueue.to_dict), "paused" when it is, and with jobs in it "up_to".
func to_dict() -> Dictionary:
	var d := queue.to_dict()
	if paused:
		d.paused = true
	if up_to >= 0.0 and not queue.jobs.is_empty():
		d.up_to = snappedf(up_to, 0.01)
	return d


## Puts back the queue of a save (to_dict).
func from_dict(d: Dictionary) -> void:
	queue.from_dict(d)
	paused = d.get("paused") is bool and d.paused and not queue.jobs.is_empty()
	var was: Variant = d.get("up_to")
	up_to = float(was) if (was is float or was is int) and is_finite(float(was)) else -1.0


## Whether the queue is catching up with the world its character came back to (AwayWork): what it makes now, it made
## while they were away.
func catching_up() -> bool:
	return _away != null


## The stations near the character that it may use (a claim's: with its rights): item id -> true.
func stations() -> Dictionary:
	return placed.stations_near(who.position + Vector3(0.0, 0.5, 0.0), REACH, who)


## What the character crafts from now (Stock): its bag and the chests near it may open.
func stock():
	return Stock.of(who, placed)


## The recipes the character knows, in the order of the data files.
func recipes() -> Array:
	return knowledge.recipes()


## Gives what recipe `r` makes into the bag for nothing, known or not, with no materials,
## station or tools, while the rules allow it (playtest «Бесплатные предметы»); returns
## how many went into the bag (0 when not allowed or the bag is full).
func give_free(r: Dictionary) -> int:
	if not rules.free_items or r.is_empty() or not Crafting.possible(r):
		return 0
	return who.give(r.makes, r.count, 0, Inventory.NORMAL, Picture.made(r.makes))


## One of every thing of the game into the bag, made wider for them (by 8 slots, a row),
## while the rules allow it (playtest «Бесплатные предметы»); returns how many went in.
func give_all() -> int:
	if not rules.free_items:
		return 0
	var inv = who.inventory
	var free: int = inv.slots.slice(0, inv.base).count(null)
	var more: int = maxi(0, Items.IDS.size() - free)
	inv.grow(inv.grown + int(ceil(more / float(Inventory.HOTBAR))) * Inventory.HOTBAR)
	var got := 0
	for id: String in Items.IDS:
		got += inv.add(id, 1)
	who.say(Lang.line("[got_every_thing_d]", [got]))
	return got


## The bag back to its own slots after give_all (the playtest switch turned off): what the
## slots taken away held goes into free ones, the rest is gone; returns how many stacks were.
func take_back_all() -> int:
	return who.inventory.grow(0)


## Why recipe `r` cannot be started now; "" when it can.
func why_not(r: Dictionary) -> String:
	return _why_not(r, stock())


## Why recipe `r` cannot be started now with what `from` (a Stock or a bag) holds (see why_not).
func _why_not(r: Dictionary, from) -> String:
	if not knowledge.knows(r) and not Crafting.level_reached(r, knowledge.skills):
		return Lang.line("[needs_skill]", [Skills.of_role(Crafting.skill_role(r)).title, int(r.level)])
	var near := stations()
	var e := alone_station(r) if works_alone(r) else {}
	# Work is laid into a station whose fire is cold too, and waits for it.
	if not e.is_empty():
		near[r.at] = true
	var why := Crafting.why_not(r, from, near, season())
	if why == "" and works_alone(r):
		if e.is_empty() or (e.items.room_for(r.makes) < 1 if Crafting.puts(r) \
				else not StationLoads.has_room(self, e, r, StationLoads.main_of(r, from))):
			return Lang.line("[station_full]", [Items.title(r.at)])
	return why


## The season of the clock (an index of Clock.SEASON_IDS), -1 with no clock.
func season() -> int:
	var clock = who.get("clock")
	return clock.season if clock != null else -1


## Queues recipe `r` `times` times, as many as the materials allow, what it makes dyed
## with dye `dye` (one of it each time; "" none); returns how many. With `parts`
## PARTS_WITH (the player's switch «Делать вместе с заготовками») the parts it lacks are
## queued before it where what is there makes them (parts_plan); with PARTS_ONLY only
## those parts are queued (the craft tab's «>|»), and how many of them is returned. What is
## made at a station that works by itself (works_alone) is laid into it instead (leave).
func start(r: Dictionary, times := 1, dye := "", parts := PARTS_NONE) -> int:
	var from = stock()
	var why_dye := dye_why_not(r, dye, from)
	if why_dye != "":
		who.nag("craft", why_dye)
		return 0
	if works_alone(r) and (parts == PARTS_NONE or _why_not(r, from) == ""):
		return leave(r, times, dye, from)
	var n := 0
	while n < times and _why_not(r, from) == "" and queue.add(r, from, dye):
		n += 1
	if n < times and parts != PARTS_NONE and _ready_but_materials(r, stations(), from):
		n += _start_chain(parts_plan(r, times - n, from), r, dye, parts, from)
	if n == 0:
		var why := _why_not(r, from)
		why = why if why != "" or dye == "" else "[no_dye_left]"
		who.nag("craft", why if why != "" else "[the_queue_is_full]")
	return n


## Starts chain `chain` (parts_plan's: the parts of recipe `r` first, then `r` as many times as they are for) of what
## `from` holds: a recipe worked at standing by it is queued, to take its materials when it comes first; one made at a
## station that works by itself (works_alone) is laid into it, when all it is made of is there. What is made of such a
## station's work waits till it is done there, to be asked for again then. With PARTS_ONLY `r` itself is left out. Returns
## how many times `r` was started, or with none of it how many parts.
func _start_chain(chain: Array, r: Dictionary, dye: String, parts: int, from) -> int:
	# The items that will only be there once a station near is done with them.
	var late := {}
	var own := 0
	var others := 0
	for g: Array in CraftPlan.rows(chain):
		var k: Dictionary = g[0]
		var its: bool = k.id == r.id
		if its and parts == PARTS_ONLY:
			continue
		var waits: bool = k.needs.keys().any(func(id: String) -> bool: return late.has(id))
		if waits or works_alone(k):
			late[k.makes] = true
		var n := 0
		if works_alone(k) and not waits and _why_not(k, from) == "":
			n = leave(k, g[1], dye if its else "", from)
		while not late.has(k.makes) and n < g[1] and queue.add(k, from, dye if its else "", true):
			n += 1
		own += n if its else 0
		others += 0 if its else n
		# The queue is full.
		if not late.has(k.makes) and n < g[1]:
			break
	return own if own > 0 else others


## Whether recipe `r` is made at a station that works by itself (Items.alone: a kiln, a forge, a
## bloomery, a drying rack, a smokehouse, a compost bin), or lays its thing into a store
## (Crafting.puts: juice into the fermenting barrel, bait into a trap): what it is made of is laid
## in there (leave), nothing is queued and nobody stands by it.
static func works_alone(r: Dictionary) -> bool:
	return r.get("at", "") != "" and (Items.alone(r.at) > 0.0 or Crafting.puts(r))


## The station near the character that the work of recipe `r` is left at (Placed.alone_station): of its kind, one at
## work before a cold one, with the most free slots ({} for none near).
func alone_station(r: Dictionary) -> Dictionary:
	return placed.alone_station(who.position + Vector3(0.0, 0.5, 0.0), REACH, r.at, who)


## The stations near that the work of recipe `r` may be left at, nearest first, their fires cold or
## burning (Placed.left_at).
func alone_stations(r: Dictionary) -> Array:
	return placed.left_at(who.position + Vector3(0.0, 0.5, 0.0), REACH, r.at, who) if r.get("at", "") != "" else []


## How many times the work of recipe `r` fills one slot of the station it is left at.
static func times_a_slot(r: Dictionary) -> int:
	return maxi(1, Items.stack_size(r.makes) / maxi(1, int(r.count)))


## The game days a full slot of recipe `r` laid into its station takes: its `time` (at the skill
## of its work) as many times over as the station says (Items.alone), in game time; none when
## crafting is instant. Bellows blowing into the station make it go faster (left_days).
func alone_days(r: Dictionary) -> float:
	if rules != null and rules.instant_craft or Crafting.puts(r):
		return 0.0
	var sk = who.get("skills")
	var pace: float = 1.0 if sk == null else maxf(0.05, sk.pace(role_of(r)))
	return float(r.time) * pace * Items.alone(r.at) / Clock.DAY_LENGTH


## The game days until the work of recipe `r`, left now `times` times (a full slot by default), is ready: the share of
## its alone_days so many take (StationLoads.days_of) at the pace of the bellows blowing into the station it is left at
## (`e`, by default alone_station).
func left_days(r: Dictionary, e := {}, times := 0) -> float:
	var at := e if not e.is_empty() else alone_station(r)
	var n := times if times > 0 else times_a_slot(r)
	return StationLoads.days_of(self, r, mini(n, times_a_slot(r))) / (1.0 if at.is_empty() else placed.blown(at))


## Leaves the work of recipe `r`, `times` times as the materials in `from` and the station's
## slots allow, at the station near that works by itself (alone_station; decisions of 2026-12-19,
## «пассивные станки», and 273): the materials are laid into its slots (StationLoads.fill) and
## turn there into what it makes by themselves, and the character is free to go. Returns how many
## times.
func leave(r: Dictionary, times := 1, dye := "", from = null) -> int:
	from = from if from != null else stock()
	if Crafting.puts(r):
		return put_in(r, times, from)
	var e := alone_station(r)
	var n := 0
	if not e.is_empty() and _why_not(r, from) == "":
		n = StationLoads.fill(self, e, r, times, from, StationLoads.main_of(r, from), dye)
		StationLoads.hand_empties(self, r, n)
	if n == 0:
		var why := _why_not(r, from)
		who.nag("craft", why if why != "" else Lang.line("[station_full]", [Items.title(r.at)]))
		return 0
	var count := n * int(r.count)
	var what: String = Lang.line("[item_count]", [r.title, count]) if count > 1 else r.title
	who.say(Lang.line("[left_to_cook]", [what]) if Items.quick(r.at) \
		else Lang.line("[left_to_work]", [what, maxi(1, ceili(left_days(r, e, n) * 24.0))]))
	return n


## Lays the thing of recipe `r` (Crafting.puts: juice, a bait) `times` times, as many as `from`
## holds and the store near (alone_station) has room for, into that store at once, each as it
## was taken (its age, its quality: a juice half spoilt is half fermented, as dragged in), for
## the store to work on by its own rule (what ferments ferments, a bait lures); no skill
## points, no wear (decision 230, backlog 2с item 2). Returns how many times.
func put_in(r: Dictionary, times := 1, from = null) -> int:
	from = from if from != null else stock()
	var e := alone_station(r)
	# Not out of the store it goes into.
	if from is Stock and not e.is_empty():
		from = Stock.new(from.bag, from.chests.filter(func(c) -> bool: return c != e.items))
	var n := 0
	while n < times and not e.is_empty() and _why_not(r, from) == "":
		var took := []
		if not Crafting.take(r, from, took):
			break
		for t: Array in took:
			var q := Inventory.took_quality(t)
			var k: int = e.items.add(t[0], t[1], t[2], null, q)
			if k < t[1]:
				Inventory.give_or_lay(who, t[0], t[1] - k, t[2], q)
		n += 1
	if n == 0:
		var why := _why_not(r, from)
		who.nag("craft", why if why != "" else Lang.line("[station_full]", [Items.title(r.at)]))
		return 0
	who.say(Lang.line("[put_into_s]", [Items.title(r.makes), n, Items.title(r.at)]))
	made.emit(r)
	return n


## The recipes to queue, in order, to make recipe `r` up to `times` times with the parts
## it lacks made first from what `from` (a Stock; the character's by default) holds
## (CraftPlan.plan): the recipes the character knows, each startable but for its
## materials, within the room left in the queue; [] when it cannot be, or needs no parts.
func parts_plan(r: Dictionary, times := 1, from = null) -> Array:
	if from == null:
		from = stock()
	var near := stations()
	if not _ready_but_materials(r, near, from):
		return []
	# Asked of each recipe once a plan: looking for a station with a slot free walks the things near.
	var ready := {}
	return CraftPlan.plan(r, times, from, recipes(), func(k: Dictionary) -> bool:
		if not ready.has(k.id):
			ready[k.id] = _ready_but_materials(k, near, from)
		return ready[k.id], queue.room())


## What is getting ready in the stations near that work by themselves (Inventory.works), item id -> how many; with
## `at_work` only in those at work now (Placed.works_at: a fire burning).
func getting_ready(at_work := false) -> Dictionary:
	var out := {}
	for e: Dictionary in placed.stores_near(who.position + Vector3(0.0, 0.5, 0.0), CHEST_REACH, who):
		if not StationLoads.takes(e) or at_work and not placed.works_at(e):
			continue
		for i: int in e.items.works:
			var gives: Array = e.items.made_of(i)
			if not gives.is_empty():
				out[gives[0]] = out.get(gives[0], 0) + gives[1]
	return out


## How many of item `id` the jobs of the queue make (their recipes' counts).
func queued_count(id: String) -> int:
	var n := 0
	for j: Dictionary in queue.jobs:
		var r := Crafting.get_recipe(j.recipe)
		if r.get("makes", "") == id:
			n += int(r.count)
	return n


## What to ask the workshop to start (start) for the items of `short` (item id -> how many
## are short; «Сделать недостающее» for a blueprint, plan/backlog.md 2з item 5): for each,
## the first recipe the character knows that makes it and can be started now, by itself
## or with the parts it lacks made first (parts_plan, as «Делать вместе с заготовками»);
## [recipe id, times] each, the most short first. An item no recipe can make now is left
## out, and one whose parts are on their way (parts_coming).
func lacking_jobs(short: Dictionary) -> Array:
	var ids := short.keys()
	ids.sort_custom(func(x: String, y: String) -> bool:
		return short[x] > short[y] if short[x] != short[y] else x < y)
	var from = stock()
	var out := []
	for id: String in ids:
		if int(short[id]) <= 0:
			continue
		for r: Dictionary in recipes():
			if r.makes != id or Crafting.puts(r):
				continue
			var now := _why_not(r, from) == ""
			var chain := [] if now else parts_plan(r, 1, from)
			if not now and chain.is_empty():
				continue
			if not parts_coming(chain):
				out.append([r.id, ceili(float(short[id]) / maxf(1.0, float(r.count)))])
			break
	return out


## Whether chain `chain` (parts_plan's) waits: part of it is made in a station that works by itself, and something it is
## made with is getting ready there already, or is in the queue. Asked for now, that would only be made once more.
func parts_coming(chain: Array) -> bool:
	if not chain.any(works_alone):
		return false
	var parts := {}
	for k: Dictionary in chain.filter(func(c: Dictionary) -> bool: return c.id != chain[-1].id):
		parts[k.makes] = true
	return queued_any(parts)


## Whether a job of the queue, or what is getting ready in a station near, makes one of the items of `ids` (item id ->
## anything).
func queued_any(ids: Dictionary) -> bool:
	return queue.jobs.any(func(j: Dictionary) -> bool: return ids.has(Crafting.get_recipe(j.recipe).get("makes", ""))) \
		or not ids.is_empty() and getting_ready().keys().any(func(id: String) -> bool: return ids.has(id))


## Whether recipe `r` could be started now but for its materials: known, in season, its station
## among `near` (one that works by itself with a slot free), its tools in `from`; never one that
## only lays its thing into a store.
func _ready_but_materials(r: Dictionary, near: Dictionary, from) -> bool:
	return not Crafting.puts(r) and (knowledge.knows(r) or Crafting.level_reached(r, knowledge.skills)) and Crafting.in_season(r, season()) \
		and (r.at == "" or near.has(r.at)) and Crafting.lacks_tool(r, from) == "" and (not works_alone(r) or _takes_in(r))


## Whether a station near that works by itself has a slot free for recipe `r`.
func _takes_in(r: Dictionary) -> bool:
	var e := alone_station(r)
	return not e.is_empty() and e.items.slots.has(null)


## Why what recipe `r` makes cannot be dyed with dye `dye` ("" none: it can); "" when it
## can.
func dye_why_not(r: Dictionary, dye: String, from = null) -> String:
	if dye == "":
		return ""
	if not Items.is_dye(dye) or not Items.dyeable(r.get("makes", "")):
		return "[cannot_be_dyed]"
	if (from if from != null else stock()).count(dye) < 1:
		return "[no_dye_left]"
	return ""


## Cancels job `i` of the queue; its materials go back into the bag (or a chest near, _receive).
func cancel(i: int) -> void:
	_give_back(queue.cancel(i))
	if queue.jobs.is_empty():
		paused = false


## Puts materials `parts` a job took (CraftQueue.jobs) back as they were: as worn, as good, in their dye and by their
## maker (see _receive).
func _give_back(parts: Array) -> void:
	for s: Array in parts:
		_receive(s[0], s[1], Inventory.worn_of(s), Inventory.took_quality(s), Inventory.took_text(s))


## Cancels the row of the queue job `i` is in (CraftQueue.groups: the jobs of one recipe
## side by side, one cell «×N»), the last first.
func cancel_row(i: int) -> void:
	for g: Array in queue.groups():
		if i >= g[0] and i < g[0] + g[1]:
			for k in range(g[0] + g[1] - 1, g[0] - 1, -1):
				cancel(k)
			return


## Cancels every job of the queue, the last first.
func cancel_all() -> void:
	for i in range(queue.jobs.size() - 1, -1, -1):
		cancel(i)


## Works on the queue for `delta` seconds; the materials of jobs whose recipe is gone
## come back first (CraftQueue.lost), then one whose character was out of the world catches up with it (AwayWork).
func update(delta: float) -> void:
	if not queue.lost.is_empty():
		_give_back(queue.lost)
		queue.lost.clear()
	if _away != null:
		if not _away.step(self):
			return
		_away = null
	var clock = who.get("clock")
	if clock != null:
		up_to = clock.ran
	if paused:
		return
	if not queue.jobs.is_empty() and queue.jobs[0].get("wait", false):
		var first := Crafting.get_recipe(queue.jobs[0].recipe)
		if not first.is_empty() and _can_work(first) and not claim_first():
			return
	# A job a frame when crafting is instant; the skill of its work makes it faster.
	var work := 1e9 if rules.instant_craft else delta / _pace()
	for job: Dictionary in queue.step(work, _can_work):
		finish(job, quality_cap(job.recipe))


## A job queued after its parts takes its materials as it comes first (CraftQueue.claim); when they are gone (spent
## meanwhile) it is cancelled, and false.
func claim_first() -> bool:
	if queue.claim(stock()):
		return true
	who.nag("craft", Lang.line("[parts_ran_short]", [Crafting.get_recipe(queue.jobs[0].recipe).title]))
	cancel(0)
	return false


## Gives what `job` done (one of CraftQueue.step) made: as good as its materials, no better than the hand, the
## station and the recipe allow (`cap`, quality_cap); its tools wear, the skill of its work grows. One done while
## the character was out of the world (`away`, AwayWork) is told by that, with the others.
func finish(job: Dictionary, cap: int, away: AwayWork = null) -> void:
	var r: Dictionary = job.recipe
	var got := Crafting.outputs(r, job.n)
	var sk = who.get("skills")
	if sk != null:
		# A skilled hand makes one more now and then (cooking, butchering).
		var more := yield_role(r)
		if more != "" and sk.extra(more):
			got[r.makes] = got.get(r.makes, 0) + 1
	var q := Quality.made(r, job.took, cap)
	for id: String in got:
		# A vessel of water holds what the vessels taken held, less what boiled off.
		var worn := 0
		if id == r.makes and Items.holds(id) > 0:
			worn = Items.holds(id) - Crafting.water_out(r, job.get("took", []))
		var own: String = job.get("dye", "") if id == r.makes else ""
		if own == "" and Items.get_item(id).get("day_plate", false):
			own = _plate()
		var text := Marks.join(id, own if own != "" else Picture.made(id), Mastery.signature(who, id))
		var fine: Array[String] = []
		if id != r.makes:
			# A pearl in a mussel is a find like any other (Specimens).
			fine = Specimens.fine_of(id, got[id])
			for one in fine:
				_receive(id, 1, 0, q, one, away)
		if got[id] > fine.size():
			_receive(id, got[id] - fine.size(), worn, by_hand(r, id, q), text, away)
		if id != r.makes:
			beside.emit(id)
	wear_tools(r)
	who.note("crafted", r.count)
	learn(r)
	if away != null:
		away.note_made(r.makes, got[r.makes])
	else:
		who.say(Lang.line("[done]", [r.title]))
	made.emit(r)


## The words on the plate of a thing made now of what fell from the sky (`day_plate`): the day the last stone did
## (Calendar.last_fall), "" for none.
func _plate() -> String:
	var clock: Variant = who.get("clock")
	return str(clock.calendar.last_fall) if clock != null and clock.calendar.last_fall >= 0 else ""


## The quality of thing `id` that a work of recipe `r` of quality `q` gives: what the recipe is for comes out better
## the more things of its kind the hand has made (Mastery), its by-products do not.
func by_hand(r: Dictionary, id: String, q: int) -> int:
	return Quality.mastered(r, q, Mastery.bonus(who.get("skills"), id)) if id == r.makes else q


## Recipe `r` was made: the skill of its work grows, and the hand at that kind of thing (Mastery).
func learn(r: Dictionary) -> void:
	var sk = who.get("skills")
	if sk != null:
		Mastery.learn(sk, r, sk.gain_recipe(role_of(r), r.get("dish", r.id), points_of(r)))


## The most what recipe `r` makes can be at the skill of its work (Quality.skill_cap)
## and at the best station near that makes it (its `quality_cap`: a campfire cooks
## plainer than a fireplace), of `near` (as stations; by default those near now).
func quality_cap(r: Dictionary, near: Variant = null) -> int:
	var cap := Quality.MAX
	var sk = who.get("skills")
	if sk != null:
		cap = Quality.skill_cap(sk.share_of(role_of(r)), sk.quality_most(role_of(r)))
	if r.get("at", "") != "":
		var best := 0
		for id: String in (near if near != null else stations()):
			var it := Items.get_item(id)
			if id == r.at or r.at in it.get("serves", []):
				best = maxi(best, int(it.get("quality_cap", Quality.MAX)))
		cap = mini(cap, best if best > 0 else int(Items.get_item(r.at).get("quality_cap", Quality.MAX)))
	return cap


## The points recipe `r` made gives the skill of its work before REPEAT_FADE: its time, at
## least the skill's `each` (cooking: a dish is worth more than its few seconds).
static func points_of(r: Dictionary) -> float:
	return maxf(float(r.time), float(Skills.of_role(role_of(r)).get("each", 0.0)))


## The skill (SkillSet role) recipe `r` is the work of: cooking on a fire, the smith's at
## a forge or an anvil, or the craft (Crafting.work_role).
static func role_of(r: Dictionary) -> String:
	return Crafting.work_role(r)


## The skill whose level gives one more of what recipe `r` makes now and then: herbalism
## for a medicine or a tea, cooking for what else is cooked, hunting for cutting up a beast's
## carcass; "" for none.
static func yield_role(r: Dictionary) -> String:
	if role_of(r) == "heal":
		return "heal"
	if r.get("process", "craft") == "cook":
		return "cook"
	for id: String in r.get("needs", {}):
		if AiRules.CARCASSES.has(id):
			return "hunt"
	return ""


## The seconds recipe `r` takes `who` at the level of the skill of its work (and at a station
## with bellows, faster: blow_of).
func time_of(r: Dictionary) -> float:
	var sk = who.get("skills")
	return float(r.time) * (1.0 if sk == null else sk.pace(role_of(r))) / _haste() / blow_of(r)


## How many times faster recipe `r` goes at its station near with bellows blowing into it
## (Placed.blow_pace); 1 by hand or without.
func blow_of(r: Dictionary) -> float:
	if r.get("at", "") == "":
		return 1.0
	return placed.blow_pace(who.position + Vector3(0.0, 0.5, 0.0), REACH, r.at, who)


## What is left of the time of the first job of the queue at the skill of its work.
func _pace() -> float:
	if queue.jobs.is_empty():
		return 1.0 / _haste()
	var r := Crafting.get_recipe(queue.jobs[0].recipe)
	return pace_of(r, blow_of(r))


## The seconds a second of the work of recipe `r` takes at the skill of its work, `blow` times faster with
## bellows blowing into its station (blow_of).
func pace_of(r: Dictionary, blow: float) -> float:
	var sk = who.get("skills")
	return (1.0 if sk == null else maxf(0.05, sk.pace(role_of(r)))) / _haste() / blow


## The playtest multiplier of the pace of work of `who` (Character.haste), 1 for none,
## times the pace of the others helping at the station (Character.crew_pace, Crews).
func _haste() -> float:
	var h = who.get("haste")
	var crew = who.get("crew_pace")
	return (1.0 if h == null else maxf(1.0, h)) * (1.0 if crew == null else maxf(1.0, crew))


## What job `r` waits for to be worked on, named for the window: its station or a tool of
## a class it needs, missing; "" when nothing.
func waits_for(r: Dictionary) -> String:
	if r.at != "" and not stations().has(r.at):
		return Items.title(r.at)
	var kind := Crafting.lacks_tool(r, who.inventory)
	if kind != "":
		return Items.tool_title(kind)
	return ""


func _can_work(r: Dictionary) -> bool:
	return waits_for(r) == ""


## Whether the first job waits for its station or a tool.
func waiting() -> bool:
	return not queue.jobs.is_empty() and not _can_work(Crafting.get_recipe(queue.jobs[0].recipe))


## Puts `n` of item `id` worn by `worn` of quality `q`, saying `text` (its slot's: a dye or a picture, who made it),
## into the bag; what does not fit goes into the chests near (_into_chests), and only
## with no room there on the ground at the feet, the bag full. Made while the character was out of the world
## (`away`, AwayWork), it is told, and laid at the feet, by that with the rest.
func _receive(id: String, n: int, worn := 0, q := Quality.NORMAL, text := "", away: AwayWork = null) -> void:
	var left := n
	if who.inventory.room_for(id) > 0:
		left -= who.give(id, n, worn, q, text, away != null)
	if left > 0 and not _dying:
		left -= _into_chests(id, left, worn, q, text, away)
	if left > 0:
		who.nag("full", "[the_bag_is_full]")
		if away != null:
			away.note_left(id, left, worn, q, text)
			return
		who.lay(id, Inventory.drop_data(Inventory.stack(id, left, worn, null, q, text)))


## The character has `n` of item `id` back, the empty vessels of what was poured into a pot (StationLoads.poured).
func hand_back(id: String, n: int) -> void:
	_receive(id, n)


## Puts up to `n` of item `id` (see _receive; `text` its slot's) into the ordinary chests within
## CHEST_REACH that the character may open (Placed.stores_near): the nearest where such a
## thing lies first, then the nearest with room, and tells which (or has `away` tell it, see _receive). Returns how
## many went in (decision 236).
func _into_chests(id: String, n: int, worn: int, q: int, text: String, away: AwayWork = null) -> int:
	var near: Array = placed.stores_near(who.position + Vector3(0.0, 0.5, 0.0), CHEST_REACH, who, true)
	var alike := near.filter(func(e: Dictionary) -> bool: return e.items.count(id) > 0)
	var left := n
	for e: Dictionary in alike + near:
		var k: int = e.items.add(id, left, worn, null, q, text) if left > 0 else 0
		if k > 0:
			left -= k
			if away != null:
				away.note_chest(id, k, e.item)
			else:
				who.say(Lang.line("[put_into_s]", [Items.title(id), k, Items.title(e.item)]))
	if left < n:
		who.note("got", n - left)
		knowledge.had(id)
	return n - left


# --- Wear -------------------------------------------------------------------------

## One swing of the tool in the hand in use: it wears when wear is on, and may break. A
## tool of a class the world does not know works as bare hands and does not wear by it.
func use_tool() -> void:
	var id: String = who.held()
	if not (Tools.is_tool_item(id) or not Tools.weapon(id).is_empty()) or not rules.tool_wear:
		return
	# A skilled hand spares the tool now and then (the skill's `care`).
	var sk = who.get("skills")
	if sk != null and sk.spares(Tools.role_of(id)):
		return
	if who.inventory.wear_tool(id, Items.get_item(id).durability):
		who.say(Lang.line("[broke]", [Items.title(id)]))


## Recipe `r` made wears a tool of each class it needs by its `wear` swings, when wear is
## on (a tool of any class: what lasts no swings, `durability` 0, does not wear).
func wear_tools(r: Dictionary) -> void:
	if r.wear <= 0 or not rules.tool_wear:
		return
	var sk = who.get("skills")
	for kind: String in r.tools:
		var id := Tools.held_of(who.inventory, kind)
		if id == "":
			continue
		for i: int in r.wear:
			if sk != null and sk.spares(role_of(r)):
				continue
			if who.inventory.wear_tool(id, Items.get_item(id).durability):
				who.say(Lang.line("[broke]", [Items.title(id)]))
				break


## Why the tool in bag slot `i` cannot be repaired now; "" when it can (worn, or ground down by a whetstone).
func why_not_repair(i: int) -> String:
	var inv = who.inventory
	var s = inv.slots[i]
	if s == null or inv.worn(i) == 0 and Inventory.ground_of(s) == 0:
		return "[nothing_to_repair]"
	var benches := Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).repairs)
	if benches.is_empty():
		return "[nowhere_to_repair_no_repair]"
	var near := stations()
	if not benches.any(func(id: String) -> bool: return near.has(id)):
		return Lang.line("[repaired_at_a_station]", [Items.title(benches[0])])
	var item := Items.get_item(s[0])
	var short := {}
	for id in item.repair:
		if inv.count(id) < item.repair[id]:
			short[id] = item.repair[id] - inv.count(id)
	if not short.is_empty():
		return Lang.line("[missing]", [Crafting.amounts_text(short)])
	return ""


## The dye vats (items with `washes`) there are.
static func vats() -> Array:
	return Array(Items.IDS).filter(func(id: String) -> bool: return Items.get_item(id).get("washes", "") != "")


## Why the thing in bag slot `i` cannot be dyed with dye `dye` at a vat near, or washed
## back to its own colours (`dye` ""); "" when it can.
func why_not_redye(i: int, dye: String) -> String:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not Items.dyeable(s[0]) or dye != "" and not Items.is_dye(dye):
		return "[cannot_be_dyed]"
	var near := stations()
	var at: Array = vats().filter(func(id: String) -> bool: return near.has(id))
	if at.is_empty():
		var all := vats()
		return Lang.line("[dyed_at_a_station]", [Items.title(all[0])]) if not all.is_empty() else "[cannot_be_dyed]"
	var had: String = Inventory.dye_of(s)
	if dye == had:
		return "[already_this_colour]"
	var needs: String = dye if dye != "" else Items.get_item(Items.get_item(at[0]).washes).id
	if inv.count(needs) < int(s[1]):
		return Lang.line("[missing]", [Crafting.amounts_text({needs: int(s[1]) - inv.count(needs)})])
	return ""


## Dyes the thing in bag slot `i` with dye `dye` at a vat near, a portion for each in the
## stack, or washes it back to its own colours (`dye` "") with the vat's `washes`; true if
## done.
func redye(i: int, dye: String) -> bool:
	var why := why_not_redye(i, dye)
	if why != "":
		who.nag("craft", why)
		return false
	var inv = who.inventory
	var s: Array = inv.slots[i]
	var near := stations()
	var vat: String = vats().filter(func(id: String) -> bool: return near.has(id))[0]
	var needs: String = dye if dye != "" else Items.get_item(Items.get_item(vat).washes).id
	var id: String = s[0]
	inv.remove(needs, int(s[1]))
	inv.set_dye(i, dye)
	who.say(Lang.line("[dyed_s]" if dye != "" else "[washed_s]", [Items.title(id)]))
	return true


## The things set down that can be dyed (Items.dyeable) within its `dye_reach` cells of a dye vat
## near, nearest the vat first: each dyed anew or washed where it stands (redye_placed).
func placed_to_redye() -> Array:
	var p: Vector3 = who.position + Vector3(0.0, 0.5, 0.0)
	var cell: float = WorldData.CELL
	var c := p / cell
	var r := REACH / cell
	var found := {}
	var out := []
	for v: Dictionary in placed.near(Vector2i(floori(c.x - r) - 1, floori(c.z - r) - 1), Vector2i(floori(c.x + r), floori(c.z + r))):
		var reach: float = Items.get_item(v.item).get("dye_reach", 0.0)
		if Items.get_item(v.item).get("washes", "") == "" or reach <= 0.0 or placed.center(v).distance_to(p) > REACH:
			continue
		var at: Vector3 = placed.center(v)
		var vc := at / cell
		var things := []
		for e: Dictionary in placed.near(Vector2i(floori(vc.x - reach) - 1, floori(vc.z - reach) - 1),
				Vector2i(floori(vc.x + reach), floori(vc.z + reach))):
			var d: float = placed.center(e).distance_to(at)
			if not found.has(e.key) and Items.dyeable(e.item) and not placed.is_light(e) and d <= reach * cell:
				found[e.key] = true
				things.append([d, e])
		things.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		out.append_array(things.map(func(t: Array) -> Dictionary: return t[1]))
	return out


## Why thing `e` set down cannot be dyed with dye `dye` by a vat near (washed with the vat's `washes`
## for `dye` ""); "" when it can.
func why_not_redye_placed(e: Dictionary, dye: String) -> String:
	if e.is_empty() or not Items.dyeable(e.item) or dye != "" and not Items.is_dye(dye):
		return "[cannot_be_dyed]"
	if not placed_to_redye().has(e):
		var all := vats()
		return Lang.line("[dyed_at_a_station]", [Items.title(all[0])]) if not all.is_empty() else "[cannot_be_dyed]"
	if e.get("text", "") == dye:
		return "[already_this_colour]"
	if not placed.lets(who, e, "build"):
		return "[this_is_someone_elses_territory]"
	var needs := _redye_needs(dye)
	if who.inventory.count(needs) < 1:
		return Lang.line("[missing]", [Crafting.amounts_text({needs: 1})])
	return ""


## Dyes thing `e` set down by a vat near with a portion of dye `dye`, or washes it back to its own
## colours (`dye` "") with a portion of the vat's `washes`; true if done.
func redye_placed(e: Dictionary, dye: String) -> bool:
	var why := why_not_redye_placed(e, dye)
	if why != "":
		who.nag("craft", why)
		return false
	var needs := _redye_needs(dye)
	if not placed.dye(who, e, dye):
		return false
	who.inventory.remove(needs, 1)
	who.say(Lang.line("[dyed_s]" if dye != "" else "[washed_s]", [Items.title(e.item)]))
	return true


## What dyeing anew with dye `dye` takes: the dye, or for washing ("") what the first vat washes with.
static func _redye_needs(dye: String) -> String:
	if dye != "":
		return dye
	var all := vats()
	return Items.get_item(Items.get_item(all[0]).washes).id if not all.is_empty() else ""


## Repairs the tool in bag slot `i` with the materials of its `repair`; true if done.
func repair(i: int) -> bool:
	var why := why_not_repair(i)
	if why != "":
		who.nag("repair", why)
		return false
	var inv = who.inventory
	var item := Items.get_item(inv.slots[i][0])
	for id in item.repair:
		inv.remove(id, item.repair[id])
	inv.mend(i)
	who.say(Lang.line("[repaired]", [item.title]))
	return true
