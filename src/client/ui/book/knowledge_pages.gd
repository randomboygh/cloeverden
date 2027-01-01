extends "res://src/client/ui/book/knowledge_pictures.gd"
## The knowledge book's part (KnowledgeBook) with the cards: what the right side says of an item, a creature, a plant,
## an article, a skill or a message.

const ContentWays := preload("res://src/shared/content/content_ways.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Hallmarks := preload("res://src/client/common/hallmarks.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const SkillEffects := preload("res://src/client/ui/character/skill_effects.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const FirstDayRows := preload("res://src/client/ui/book/first_day_rows.gd")
const MessageList := preload("res://src/client/ui/book/message_list.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const WayWords := preload("res://src/client/ui/book/way_words.gd")
## A creature's picture: as big as a row's icon in a list, larger on its card (within
## the head's square).
const PICTURE := 76
## The width of the list and of the card: a window's (Kit.WIDTH) upright; side by side on a
## landscape screen they share a window of two parts (Kit.WIDTH_DOUBLE, see layout).
const WIDTH := Kit.WIDTH
## The square of a card's picture: 2×2 bag slots (InventoryWindow.SLOT), the picture
## scaled by whole steps to fit within its frame.
const HEAD := 80
## The frame of that square on each side.
const HEAD_PAD := 2
## The square of a tip's picture on its topic's card, and the room between the tips.
const TIP_SLOT := 32
const TIP_GAP := 12
## The mark of a thing missing beside its words (_missing_line): how wide it stands, and the room between the two.
const MARK := 20
const MARK_GAP := 6
## A fish card's words for the parts of the day it bites in and its seasons (in a list).
const BITE_PARTS := {"dawn": "[book_bites_dawn]", "day": "[book_bites_day]", "dusk": "[book_bites_dusk]",
	"night": "[book_bites_night]"}
const SEASON_WORDS := {"spring": "[book_season_spring]", "summer": "[book_season_summer]",
	"autumn": "[book_season_autumn]", "winter": "[book_season_winter]"}
## How each way from an item to another is told on its card (ContentWays.item_leads), with the name of what
## it becomes: a row of its own each.
const LEAD_TEXTS := {"ferment": "[into_ferment_s]", "ripen": "[into_ripen_s]", "fill": "[into_fill_s]", "empty": "[into_empty_s]",
	"spoil": "[into_spoil_s]", "write": "[into_write_s]", "open": "[into_open_s]", "cast": "[into_cast_s]", "fly": "[into_fly_s]", "bury": "[into_bury_s]",
	"treasure": "[into_treasure_s]", "melt": "[into_melt_s]", "burn": "[into_burn_s]", "eat": "[into_eat_s]",
	"hive": "[into_hive_s]", "trap": "[into_trap_s]"}
## The most things a way shows as rows of their own, and the most names in its line (then «…»).
const WAY_ROWS := 4
const WAY_NAMES := 6
## What a tool of a class the engine knows does in the world (Tools.WORLD_KINDS).
const TOOL_DOES := {"axe": "[book_tool_axe]", "pickaxe": "[book_tool_pickaxe]", "shovel": "[book_tool_shovel]",
	"sword": "[book_tool_sword]", "scythe": "[book_tool_scythe]", "rod": "[book_tool_rod]", "leister": "[book_tool_leister]", "cast_net": "[book_tool_cast_net]", "hoe": "[book_tool_hoe]",
	"sickle": "[book_tool_sickle]", "can": "[book_tool_can]", "ice": "[book_tool_ice]", "shield": "[book_tool_shield]"}

## What was told on the screen, in the list's place on its tab (null until first shown).
var _messages: MessageList
var card_box: VBoxContainer
## The width of the list and of the card now (layout).
var _side := float(WIDTH)


## The card of message `no` (MessageLog) that names several pages: when it was told and a row for each, of what came into
## the bag with how many.
func _message_card(no: String) -> void:
	var e := _messages.entry(int(no))
	if e.is_empty():
		return
	var got: bool = e.kind == MessageLog.GOT
	_head_pic(ui_picture("take" if got else "hammer"), "[notices_got]" if got else "[notices_recipes]")
	_note(MessageList.day_of(floori(e.at), floori(_messages.log.now())) + ", " + MessageList.time_of(e))
	for title: String in e.got:
		var page: Array = pages().get(title, [])
		var text := "%s ×%d" % [Lang.t(title), e.got[title]]
		if page.is_empty():
			_note(text)
		else:
			card_box.add_child(_pic_row(page_picture(page[0], page[1]), text, go_card.bind(page[0], page[1])))
	for page: Array in _messages.pages_of(e) if not got else []:
		var item: String = card_of(page[0], page[1])[1]
		var title: String = Crafting.get_recipe(page[1]).title if page[0] == "recipe" else Items.title(item)
		card_box.add_child(_row(item, title, go_card.bind("item", item)))


## The head of a card: the picture (dark: `dim`) and the name.
func _head(item: String, title: String, dim := false) -> void:
	_head_pic(big_icon(item), title, dim)


## The head of a card: picture `texture` (dark: `dim`) in a square of 2×2 bag slots, by
## whole steps as large as fits in it, and the name.
func _head_pic(texture: Texture2D, title: String, dim := false) -> void:
	var row := Kit.row(6)
	var square := PanelContainer.new()
	square.add_theme_stylebox_override("panel", UiStyle.slot())
	square.custom_minimum_size = Vector2(HEAD, HEAD)
	square.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var middle := CenterContainer.new()
	square.add_child(middle)
	var pic := TextureRect.new()
	pic.texture = texture
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	var side := maxi(1, maxi(texture.get_width(), texture.get_height()))
	var times := maxi(1, (HEAD - 2 * HEAD_PAD) / side)
	pic.custom_minimum_size = Vector2(texture.get_width(), texture.get_height()) * times
	if dim:
		pic.modulate = SILHOUETTE
	middle.add_child(pic)
	row.add_child(square)
	var name := UiStyle.label(title, UiStyle.ACCENT)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	card_box.add_child(row)


func _facts(groups: Array) -> void:
	var facts := FactChips.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_box.add_child(UiStyle.inset(facts))
	facts.show_groups(groups)


## How wide a row of a card stands while the card scrolls: a row that asks for more widens the window.
func _card_room() -> float:
	return _side - 2 * UiStyle.BAR_GAP


func _note(text: String, color := UiStyle.MUTED) -> void:
	var l := Kit.note(text, 0.0, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _card_room()
	Kit.text_room(l)
	card_box.add_child(l)


## A strip and a row for the product of each recipe of `ids` (known first, then those nearly
## known, dark), each product once; a row opens the product's card.
func _product_rows(title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _known.has(a) and not _known.has(b))
	card_box.add_child(Kit.section("hammer", title, title))
	var done := {}
	for id: String in ids:
		var r := Crafting.get_recipe(id)
		if done.has(_one(r.makes)):
			continue
		done[_one(r.makes)] = true
		card_box.add_child(_row(r.makes, Lang.t(Items.title(r.makes)), go_card.bind("item", r.makes), _dim(r.makes)))


## A strip and a row for each item of `ids`.
func _item_rows(title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	card_box.add_child(Kit.section("bag", title, title))
	for id: String in ids:
		card_box.add_child(_row(id, Lang.t(Items.title(id)), go_card.bind("item", id)))


## Recipe `id` told whole in a thing's card, as the craft tab tells it: what it takes, where,
## with what, how long, how many it makes and what else; a thing missing is a «?», with a line on how to come by it.
func _recipe_block(id: String) -> void:
	var r := Crafting.get_recipe(id)
	# Of what is still missing the book names only what a recipe known makes; the rest is a «?» with its way.
	var missing: Array = _almost.get(id, [])
	var needs := []
	for key: String in Crafting.takes(r):
		var n: int = r.needs.get(key, r.get("any", {}).get(key.trim_prefix(Crafting.GROUP), 0))
		if key in missing and not _named(key):
			needs.append([null, "?", true, _way_to(key)])
		else:
			needs.append([_need_icon(key), "%d" % n, key in missing, Lang.t(Crafting.need_title(key))])
	var at := []
	if r.at != "":
		at.append([ItemIcons.of_item(r.at), "", false, Lang.t(Items.title(r.at))])
	else:
		at.append([ItemIcons.picture("hand"), "", false, "[by_hand_without_a_station]"])
	var tools := []
	for kind: String in r.tools:
		var name := Items.tool_title(kind)
		tools.append([ItemIcons.of_tool(kind), "", false, name.left(1).to_upper() + name.substr(1)])
	var time := [[UiStyle.icon("clock"), Lang.f("[s]", [roundi(r.time)]), false, "[crafting_time]"]]
	var also := []
	for e: Dictionary in r.also:
		var share := roundi(e.chance * 100.0)
		also.append([ItemIcons.of_item(e.item), "+%d" % e.count if share >= 100 else "%d%%" % share, false,
			Lang.t(Items.title(e.item))])
	# How many it makes, when more than one (its facts are the card's own).
	var made := []
	if r.count > 1:
		made.append([ItemIcons.of_item(r.makes), "%d" % r.count, false, Lang.t(Items.title(r.makes))])
	# The skill level it opens at (decision 202): a star with the level, red while short.
	var skill := []
	var opener := Skills.of_role(Crafting.skill_role(r))
	if int(r.get("level", 0)) > 0 and not opener.is_empty():
		skill.append([UiStyle.icon("star"), "%d" % r.level, _locked.has(id), Lang.t(opener.title)])
	_facts([["[materials]", needs], ["[where]", at], ["[with]", tools],
		["[time]", time], ["[book_skill]", skill], ["[product]", made], ["[byproduct_n2]", also]])
	for key: String in missing:
		_missing_line(key)
	if _locked.has(id):
		_note(Lang.f("[needs_skill]", [opener.title, int(r.level)]))


## A line on thing `key` (Crafting.takes), never had, under the recipe that takes it: beside the mark it has among the
## recipe's materials, how to come by it.
func _missing_line(key: String) -> void:
	var line := Kit.row(MARK_GAP)
	var mark := FactChips.well([_need_icon(key), "", true, ""] if _named(key) else [null, "?", true, ""])
	# As wide with a «?» as with a picture: the words of several lines begin under one another.
	mark.custom_minimum_size.x = MARK
	mark.get_child(0).alignment = BoxContainer.ALIGNMENT_CENTER
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(mark)
	var words := Kit.note(_way_to(key), _card_room() - MARK - MARK_GAP, UiStyle.INK)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	card_box.add_child(line)


## How thing `key` (Crafting.takes), never had, is come by: made first by a recipe known, or found in the world.
func _way_to(key: String) -> String:
	if _named(key):
		return Lang.f("[step_first]", [Lang.t(Crafting.need_title(key))])
	return WayWords.hint(key, _knows)


## Whether the book names thing `key` (Crafting.takes) though it was never had: a recipe known makes it.
func _named(key: String) -> bool:
	return Crafting.items_for(key).any(func(item: String) -> bool: return not _dim(item))


static func _need_icon(key: String) -> Texture2D:
	return ItemIcons.of_group(key.trim_prefix(Crafting.GROUP)) if key.begins_with(Crafting.GROUP) else ItemIcons.of_item(key)


## The things recipes `ids` take, each a row to its card: their stations and materials;
## never thing `id` itself, nor a missing one the book does not name (_named).
func _ingredient_rows(id: String, ids: Array) -> void:
	var things := []
	for rid: String in ids:
		var r := Crafting.get_recipe(rid)
		var missing: Array = _almost.get(rid, [])
		for item: String in [r.at] + r.needs.keys():
			if item != "" and Items.has(item) and not item in things and _one(item) != _one(id) \
					and (not item in missing or _named(item)):
				things.append(item)
	_item_rows("[book_things_in_it]", things)


func _item_card(id: String) -> void:
	var dim := _dim(id)
	_head(id, Lang.t(Items.title(id)), dim)
	if not dim:
		_facts(FactChips.item_groups(id, 1))
	var kind: String = Items.get_item(id).get("tool", "none")
	if TOOL_DOES.has(kind):
		_note(TOOL_DOES[kind])
	# The skill whose work this tool does (decision 202): it grows as the tool is used.
	var led := Skills.of_role(Tools.ROLE_OF.get(kind, ""))
	if not led.is_empty():
		_note(Lang.f("[book_tool_skill_s]", [Lang.t(led.title)]))
	_ways_rows(id)
	var deep: int = Items.get_item(id).get("found", {}).get("below", 0)
	if deep > 0:
		var metres := deep * WorldData.CELL
		_note(Lang.f("[only_deep_underground_s_m]", [str(int(metres)) if is_equal_approx(metres, roundf(metres)) else str(metres)]))
	if float(Items.get_item(id).get("burrows", {}).get("share", 0.0)) > 0.0:
		_note(Lang.t("[dug_where_sand_bubbles]"))
	if Items.get_item(id).get("left_by_whale", false):
		_note(Lang.t("[floats_where_a_sperm_whale_dived]"))
	# How it is made: each recipe whole (the known first), then what they take.
	var makes := _recipes_of(id)
	if not makes.is_empty():
		card_box.add_child(Kit.section("hammer", "[how_it_is_made]", "[how_it_is_made]"))
		for rid: String in makes:
			if rid != makes[0]:
				card_box.add_child(Kit.gap(4))
			_recipe_block(rid)
		_ingredient_rows(id, makes)
	var uses := []
	var here := []
	for rid: String in _recipe_ids():
		var r := Crafting.get_recipe(rid)
		if _one(r.makes) == _one(id):
			continue
		if r.at != "" and _one(r.at) == _one(id):
			here.append(rid)
		elif r.needs.has(id) or (kind != "none" and kind in r.tools):
			if not id in _almost.get(rid, []):
				uses.append(rid)
		else:
			# Taken as one of a group (any fish): unless that group is the thing still missing.
			for g: String in r.get("any", {}):
				if Items.in_group(g).has(_one(id)) and not Crafting.GROUP + g in _almost.get(rid, []):
					uses.append(rid)
					break
	_lead_rows(id)
	_product_rows("[made_here]", here)
	_product_rows("[what_it_is_for]", uses)


## The strip «Где взять» and every way to item `id` but its recipes (ContentWays.to_item), a line or a row
## each, in the order the ways come: a thing it comes from is a row (its picture, «Бродит в бочке из: сок»,
## a tap opens its card), the world's records that give it one line («Копают: песок, глина»).
func _ways_rows(id: String) -> void:
	var ways: RefCounted = ContentWays.shared()
	var by := {}
	var order := []
	for w: Dictionary in ways.to_item(id):
		if not WayWords.TEXTS.has(w.via) and not WayWords.ALONE.has(w.via):
			continue
		if not by.has(w.via):
			by[w.via] = []
			order.append(w.via)
		if w.from != "" and not w.from in by[w.via]:
			by[w.via].append(w.from)
	if order.is_empty():
		return
	card_box.add_child(Kit.section("take", "[where_to_get]", "[where_to_get]"))
	var shown := []
	for via: String in order:
		if not WayWords.TEXTS.has(via):
			_note(Lang.t(WayWords.ALONE[via]))
			continue
		var names := []
		var rows := 0
		# Past WAY_ROWS things (every food rots into rot) they are named in a line, as the world's records are.
		var as_rows: bool = by[via].filter(func(f: String) -> bool: return WayWords.thing_of(f) != "").size() <= WAY_ROWS
		for from: String in by[via]:
			var thing := WayWords.thing_of(from)
			if thing != "" and as_rows:
				# Two things of one name (two bottles with a note) are one row.
				var text := Lang.f(WayWords.TEXTS[via], [Lang.t(Items.title(thing))])
				if not text in shown:
					shown.append(text)
					card_box.add_child(_row(thing, text, go_card.bind("item", thing), _dim(thing)))
				rows += 1
				continue
			var title := Lang.t(Items.title(thing)) if thing != "" else Lang.t(str(ways.records.get(from, {}).get("title", "")))
			if title != "" and not title in names:
				names.append(title)
		if names.size() > WAY_NAMES:
			names = names.slice(0, WAY_NAMES) + ["…"]
		if not names.is_empty():
			_note(Lang.f(WayWords.TEXTS[via], [", ".join(names)]))
		elif rows == 0 and WayWords.ALONE.has(via):
			_note(Lang.t(WayWords.ALONE[via]))


## The strip «Во что превращается» and a row for each thing item `id` turns into or gives by a way of its own
## (ContentWays.item_leads: juice ferments into cider, a bottle is filled), a tap opens its card.
func _lead_rows(id: String) -> void:
	var rows := []
	for w: Dictionary in ContentWays.shared().item_leads(id):
		var thing := WayWords.thing_of(w.to)
		if thing != "" and LEAD_TEXTS.has(w.via) and not [w.via, thing] in rows:
			rows.append([w.via, thing])
	if rows.is_empty():
		return
	card_box.add_child(Kit.section("go", "[what_it_becomes]", "[what_it_becomes]"))
	for r: Array in rows:
		card_box.add_child(_row(r[1], Lang.f(LEAD_TEXTS[r[0]], [Lang.t(Items.title(r[1]))]),
			go_card.bind("item", r[1]), _dim(r[1])))


## The titles of biomes `ids` there are, in one line.
static func _lands_of(ids: Array) -> String:
	var out := []
	for b: String in ids:
		var rec := Content.find("biomes", b)
		if not rec.is_empty():
			out.append(Lang.t(rec.title))
	return ", ".join(out)


## Whether the young one of kind `id` is born, not hatched: its mother carries it (`bears_days`).
static func _is_born(id: String) -> bool:
	for kind: String in AiRules.SPECIES:
		if AiRules.SPECIES[kind].young == id and AiRules.SPECIES[kind].bears_days > 0.0:
			return true
	return false


## The card of animal `id`: what each way it was met told (Knowledge.creature_facts).
func _creature_card(id: String) -> void:
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	var facts: Dictionary = _knows.creature_facts(id)
	_head_pic(creature_picture(id, PICTURE), Lang.t(spec.get("title", "")))
	var lands := _lands_of(spec.get("biomes", []))
	# The phenomena that bring it overhead, for a bird of passage: none of it lives here.
	var flights: Array = Phenomena.BROUGHT.get(id, []).map(Phenomena.get_record).filter(func(r: Dictionary) -> bool: return id in r.get("flocks", []))
	if lands == "" and not spec.get("grows_to", []).is_empty():
		# A young one of the yard: none lives in the wild (a calf does, in its herd).
		_note("[book_born_in_a_yard]" if _is_born(id) else "[book_hatches_in_a_yard]")
	elif flights.is_empty():
		_note(Lang.f("[book_lives_in_s]", [lands]) if lands != "" else "[book_lives_everywhere]")
	else:
		_note(Lang.f("[book_flies_over_s]", [lands]) if lands != "" else "[book_flies_over_every_land]")
		_note(Lang.f("[book_season_s]", [", ".join(flights.map(func(r: Dictionary) -> String: return Lang.t(SEASON_WORDS[r.season])))]))
	if AiRules.BORN.has(id):
		# Its mother keeps people off it, or runs from them with it.
		_note("[book_born_in_spring]" if AiRules.SPECIES[AiRules.BORN[id]].bite > 0.0 else "[book_born_in_spring_shy]")
	if Items.has(spec.get("den", "")):
		_note(Lang.f("[book_sleeps_in_s]", [Items.title(spec.den)]))
		if spec.get("winters", false):
			_note("[book_sleeps_the_winter]")
	var rare := _lands_of(spec.get("strays_to", []))
	if rare != "":
		_note(Lang.f("[book_strays_to_s]", [rare]))
	if flights.is_empty():
		_note({"day": "[book_about_by_day]", "night": "[book_about_by_night]"}.get(spec.get("active", "any"),
			"[book_about_day_and_night]"))
	if facts.has("bit"):
		_note("[book_it_butts]" if spec.get("patient", false) else "[book_it_bites]", UiStyle.DANGER)
	if facts.has("fled"):
		_note("[book_it_runs_from_people]")
	var gives := []
	if facts.has("killed") and Items.has(str(spec.get("carcass", ""))):
		gives.append(spec.carcass)
	if facts.has("tamed"):
		# What it gives kept in a yard: eggs, feathers, wool, milk, droppings.
		for field: String in ["lays", "sheds", "wool", "milk", "dung"]:
			if Items.has(str(spec.get(field, ""))):
				gives.append(spec[field])
		for f: Dictionary in spec.get("brings", []):
			if Items.has(f.item):
				gives.append(f.item)
	elif not flights.is_empty() and _knows.seen.has(Items.canon(str(spec.get("sheds", "")))):
		# What lies where a flock rested, once it was in the bag.
		gives.append(spec.sheds)
	_item_rows("[book_what_it_gives]", gives)
	if facts.has("caught"):
		var caught := []
		for field: String in ["catch", "trapped"]:
			var thing := str(spec.get(field, ""))
			if thing != "" and Items.has(thing):
				_note("[book_caught_on_a_line]" if field == "catch" else "[book_caught_in_a_trap]")
				caught.append(thing)
		_item_rows("[book_what_is_caught]", caught)
	_fish_hours(id, spec, facts)
	if facts.has("tamed"):
		var food := []
		for item: String in spec.get("tame_food", []):
			if Items.has(item):
				food.append(item)
		_item_rows("[book_eats_from_a_hand]", food)
	# A bird snare (a `trap_picky` trap) that catches it, once the snare has been in the bag: its bait.
	var snare := str(spec.get("trap_in", ""))
	if snare != "" and Items.has(snare) and Items.get_item(snare).get("trap_picky", false) and _knows.seen.has(Items.canon(snare)):
		_note("[book_caught_in_a_snare]")
		var bait := []
		for item: String in spec.get("trap_bait", []):
			if Items.has(item):
				bait.append(item)
		_item_rows("[book_snare_bait]", bait)
	if facts.size() < 3:
		_note("[book_meet_it_more]")


## A fish's hours and seasons of biting on its card (spec `bites`, `seasons`), once caught;
## «bites now» when it does; the heaviest one the player pulled out.
func _fish_hours(id: String, spec: Dictionary, facts: Dictionary) -> void:
	if str(spec.get("catch", "")) == "" or not spec.get("swims", false):
		return
	if not facts.has("caught"):
		_note("[book_catch_it_to_learn]")
		return
	var parts := []
	for p: String in spec.get("bites", []):
		parts.append(Lang.t(BITE_PARTS.get(p, p)))
	_note(Lang.f("[book_bites_s]", [", ".join(parts)]) if not parts.is_empty() else "[book_bites_any_hour]", UiStyle.INK)
	var seasons := []
	for p: String in spec.get("seasons", []):
		seasons.append(Lang.t(SEASON_WORDS.get(p, p)))
	if Phenomena.BROUGHT.has(id):
		# It is about only while the phenomenon that brings it runs.
		seasons = Phenomena.BROUGHT[id].map(func(p: String) -> String: return Lang.t(Phenomena.get_record(p).get("title", "")))
	_note(Lang.f("[book_season_s]", [", ".join(seasons)]) if not seasons.is_empty() else "[book_all_year]", UiStyle.INK)
	if _bites_now(id):
		_note("[book_bites_now]", UiStyle.GOOD)
	# The heaviest of the kind pulled out (Knowledge.records, backlog 2г item 16).
	var best := int(_knows.records.get(Items.get_item(str(spec.catch)).id, 0)) if Items.has(str(spec.catch)) else 0
	if best > 0:
		_note(Lang.f("[book_your_record]", [best / 1000.0]), UiStyle.INK)


## Whether animal `id` is a fish caught before that bites now (Fishing.bites_now).
func _bites_now(id: String) -> bool:
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	return spec.get("swims", false) and str(spec.get("catch", "")) != "" \
			and _knows.creature_facts(id).has("caught") and Fishing.bites_now(spec, game.clock)


## The card of plant `id`: once gathered, what it gives.
func _plant_card(id: String) -> void:
	var rec := Knowledge.plant_record(id)
	_head_pic(plant_head(id), Lang.t(rec.get("title", "")))
	if _knows.plants.get(id, {}).has("gathered"):
		_item_rows("[book_what_it_gives]", plant_gives(id))
		# A tree whose stump grows back (trees.yaml `stump_sprouts`, ActionsNature.sprout_stumps).
		if float(rec.get("stump_sprouts", 0.0)) > 0.0:
			_note("[book_stump_sprouts]", UiStyle.INK)
	else:
		_note("[book_gather_it_to_learn]")


## The card of article `id`: its picture, its title and its text (a skill's row: the
## skill's card).
func _article_card(id: String) -> void:
	if id.begins_with(SKILL_ROW):
		_skill_card(id.substr(SKILL_ROW.length()))
		return
	var rec := Content.find("guide", id)
	_head_pic(article_picture(id), Lang.t(rec.get("title", "")))
	if str(rec.get("description", "")) != "":
		_note(str(rec.description), UiStyle.INK)
	if not rec.get("steps", []).is_empty():
		card_box.add_child(FirstDayRows.build(self, _side))
	if rec.get("opens", "") == "insect":
		_insect_rows()
	var tips: Array = rec.get("tips", [])
	if not tips.is_empty():
		var rows := Kit.column(TIP_GAP)
		card_box.add_child(rows)
		for t: Dictionary in tips:
			rows.add_child(_tip_row(t))


## The row of tip `t` (of an article's `tips`): its picture in a small slot and its words.
func _tip_row(t: Dictionary) -> HBoxContainer:
	var row := Kit.row(6)
	var slot := PanelContainer.new()
	slot.add_theme_stylebox_override("panel", UiStyle.slot())
	slot.custom_minimum_size = Vector2(TIP_SLOT, TIP_SLOT)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	pic.texture = record_picture(t)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	slot.add_child(pic)
	row.add_child(slot)
	var words := Kit.note(t.description, _card_room() - TIP_SLOT - 6, UiStyle.INK)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	return row


## The insects caught (the items with `insect` that have been in the bag), a row each, and how many of all there
## are caught (the article on insects, backlog 2г item 12): the ones not caught yet are not named.
func _insect_rows() -> void:
	var all: Array = []
	var caught: Array = []
	for i: String in Items.IDS:
		if Items.get_item(i).get("insect", {}).get("here", false):
			all.append(i)
			if _knows.seen.has(i):
				caught.append(i)
	_item_rows("[book_insects_caught]", caught)
	_note(Lang.f("[book_insects_of]", [caught.size(), all.size()]), UiStyle.INK)


## The card of skill `id`: what it is, how it grows, the character's level and what it does
## now, and how it fades unused (the last level is not told: the user's pick 2026-12-07).
func _skill_card(id: String) -> void:
	var sk: Dictionary = Skills.BY_ID.get(id, {})
	if sk.is_empty():
		return
	_head_pic(article_picture(SKILL_ROW + id), Lang.t(sk.title))
	if str(sk.get("description", "")) != "":
		_note(str(sk.description), UiStyle.INK)
	if str(sk.get("grows", "")) != "":
		card_box.add_child(Kit.section("up", "[book_skill_grows]", "[book_skill_grows]"))
		_note(str(sk.grows), UiStyle.INK)
	var skills = game.character.skills
	var level: int = skills.level(id)
	card_box.add_child(Kit.section("person", "[book_skill_yours]", "[book_skill_yours]"))
	var now := Lang.f("[book_skill_level]", [level, int(sk.levels)])
	if Skills.is_hand(sk):
		# A mastery by the hallmark its hand puts on things now.
		var hallmark := Lang.t(Hallmarks.title(level))
		now = hallmark.left(1).to_upper() + hallmark.substr(1) + "\n" + now
	if level < int(sk.levels):
		now += Lang.f("[to_the_next]", [floori(skills.progress(id) * 100.0)])
	if skills.best_level(id) > level:
		now += Lang.f("[best_level_n]", [skills.best_level(id)])
	_note(now + SkillEffects.lines(sk, level), UiStyle.INK)
	var opens := skill_opens(sk, _knows.seen)
	if opens != "":
		card_box.add_child(Kit.section("star", "[book_skill_opens]", "[book_skill_opens]"))
		_note(opens, UiStyle.INK)
	if float(sk.fade) > 0.0:
		_note(Lang.f("[book_skill_fades]", [roundi(float(sk.fade_after)), roundi(float(sk.fade) * 100.0),
			roundi(float(sk.fade_floor) * 100.0)]))


## Opens the card of `id`, the screen before remembered (KnowledgeBook).
func go_card(_what: String, _id: String) -> void:
	pass
