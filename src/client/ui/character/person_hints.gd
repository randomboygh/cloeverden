extends RefCounted
## What the panel under the character tab tells of a skill or of a state chosen there (PersonPanel.asked): a picture and a
## name that open its page in «Книга знаний», at the right of them the skill's level and the way to the next or the time
## the state has left, small wells of numbers under captions (SkillEffects.groups), and words, as many as fit (`words`).
## A hint is a dictionary: `picture`, `name`, `side` (two short lines), `groups` (FactChips.show_groups), `words` (lines,
## the first the most needed), `next` (next_opens), `about` (the skill's description), `page` ([what, id],
## Hud.open_book_at; [] for none).

const Items := preload("res://src/shared/content/items.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Content := preload("res://src/shared/content/content.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const SkillEffects := preload("res://src/client/ui/character/skill_effects.gd")
const Hallmarks := preload("res://src/client/common/hallmarks.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Outfits := preload("res://src/shared/game/player/outfits.gd")
const OutfitList := preload("res://src/client/ui/bag/outfit_list.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## The most names told of what the next level opens.
const NEXT_NAMES := 4
## What the id of a skill's page in the book begins with (KnowledgeBook.SKILL_ROW: that script is loaded with the book).
const SKILL_PAGE := "@"


## The hint of skill `sk` of the character of `game`.
static func skill(game, sk: Dictionary) -> Dictionary:
	var skills = game.character.skills
	var level: int = skills.level(sk.id)
	var best: int = skills.best_level(sk.id)
	var way := Lang.f("[to_the_next_level]", [floori(skills.progress(sk.id) * 100.0)]) if level < sk.levels else Lang.t("[the_highest_level]")
	var words := []
	if Skills.is_hand(sk) and level > 0:
		words.append(Lang.f("[puts_hallmark_s]", [Hallmarks.title(level)]))
	if best > level:
		# By the level, not among the words: under two lines of wells there is no room for any.
		way = Lang.f("[faded_was_n]", [best])
	elif fading(skills, sk) != "":
		words.append(fading(skills, sk))
	return {
		"picture": ItemIcons.of_item(Mastery.sample(sk) if Skills.is_hand(sk) else sk.item), "name": Lang.t(sk.title),
		"side": [Lang.f("[level_of]", [level, sk.levels]), way],
		"groups": SkillEffects.groups(sk, level), "words": words,
		"next": next_opens(sk, best + 1, game.workshop.knowledge),
		"about": Lang.t(sk.get("description", "")), "page": ["guide", SKILL_PAGE + str(sk.id)],
	}


## The hint of state `s` (BodyState.state) of the character of `game`.
static func state(game, s: Dictionary) -> Dictionary:
	return {
		"picture": s.picture, "name": Lang.t(s.name),
		"side": UiStyle.text_balanced(s.left, 2).split("\n") if s.left != "" else [],
		"groups": [], "words": s.does + ([Lang.f("[came_from_s]", [Lang.t(Items.title(s.from))])] if s.from != "" else []),
		"next": [], "about": "", "page": _page_on(s, game.workshop.knowledge),
	}


## The hint of outfit `i` of the character of `game`: its warmth and how many of its things are nowhere; `found` says where
## the others are (OutfitPanel shows them).
static func outfit(game, i: int) -> Dictionary:
	var inv = game.character.inventory
	var o: Dictionary = game.character.outfits[i]
	var found := Outfits.find(inv, OutfitList.stores(game), o)
	var side := [Measure.warmer(OutfitList.warmth(inv, o, found))]
	var lacks := found.values().count(null)
	if lacks > 0:
		side.append(Lang.f("[things_missing]", [lacks]))
	return {
		"picture": UiStyle.icon(o.pic), "name": Lang.f("[outfit_called]", [OutfitList.title(o)]), "side": side,
		"groups": [], "words": [], "next": [], "about": "", "page": [], "found": found,
	}


## The page of the book on state `s`: the card of the thing that gave it, else the last of the articles open to `knows`
## (Knowledge) that name the state (`states` of a `guide` record: a narrower one comes later); [] for none.
static func _page_on(s: Dictionary, knows) -> Array:
	if s.from != "" and knows.seen.has(s.from):
		return ["item", s.from]
	var on: Array = Content.records("guide").filter(func(r: Dictionary) -> bool: return s.key in r.states and knows.reads(r))
	return ["guide", on[-1].id] if not on.is_empty() else []


## Whether skill `sk` of `skills` fades unused (decision 202), in words: the best level it comes back to, or that it is
## fading; "" when it does not.
static func fading(skills, sk: Dictionary) -> String:
	var best: int = skills.best_level(sk.id)
	if best > skills.level(sk.id):
		return Lang.f("[best_level_n]", [best]).strip_edges()
	if skills.points_of(sk.id) > 0.0 and float(skills.idle.get(sk.id, 0.0)) > float(sk.fade_after):
		return Lang.t("[fading_unused]").strip_edges()
	return ""


## What level `next` of skill `sk` opens: [the names of the recipes that the things seen would open at it
## (Knowledge.locked) and of the ready blueprints, how many it opens in all (of things not seen yet too), how many of them
## are recipes]; [] for nothing.
static func next_opens(sk: Dictionary, next: int, knows) -> Array:
	if next > int(sk.levels):
		return []
	var locked: Dictionary = knows.locked()
	var names := []
	var recipes := 0
	for r: Dictionary in Crafting.RECIPES:
		if int(r.get("level", 0)) != next or Crafting.skill_role(r) != sk.role or not Crafting.possible(r):
			continue
		recipes += 1
		if locked.has(r.id):
			names.append(Lang.t(r.title))
	var ready: Array = Blueprints.opened_at(next) if sk.role == "build" else []
	names.append_array(ready.map(func(r: Dictionary) -> String: return Lang.t(r.title)))
	return [names, recipes + ready.size(), recipes] if recipes + ready.size() > 0 else []


## That in words, with at most `most` names, or the number of the recipes alone; "" for nothing.
static func next_line(opens: Array, most := NEXT_NAMES) -> String:
	if opens.is_empty():
		return ""
	var names: Array = opens[0].slice(0, most)
	if names.is_empty():
		return Lang.f("[next_level_opens_n]", [opens[2]]).strip_edges() if opens[2] > 0 else ""
	var text := Lang.f("[next_level_opens]", [", ".join(names)]).strip_edges()
	if opens[1] > names.size():
		text += Lang.f("[and_n_more]", [opens[1] - names.size()])
	return text


## The words of hint `h` that fit in `lines` lines of `wide` UI pixels: its own `words` first, then what the next level
## opens with as many names as there is room for, then what it is about, whole or its first sentence, which goes on top.
static func words(h: Dictionary, wide: float, lines: int) -> String:
	var out := []
	var free := lines
	for w: String in h.words:
		free -= _add(out, w, wide, free)
	for most in range(NEXT_NAMES, -1, -1):
		var taken := _add(out, next_line(h.next, most), wide, free)
		free -= taken
		if taken > 0:
			break
	var about: String = h.about
	for text: String in [about, about.get_slice(". ", 0).trim_suffix(".") + "." if about != "" else ""]:
		if _add(out, text, wide, free, true) > 0:
			break
	return "\n".join(out)


## Adds `text` to `out` (on its top) if it fits in `free` lines of `wide` UI pixels: how many it takes, 0 for one left out.
static func _add(out: Array, text: String, wide: float, free: int, on_top := false) -> int:
	var n := UiStyle.text_lines(text, wide)
	if text == "" or n > free:
		return 0
	out.insert(0 if on_top else out.size(), text)
	return n
