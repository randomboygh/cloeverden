extends "res://tests/unit/test_case.gd"
## What the character tab tells of a skill and of a state (SkillEffects, BodyState, PersonHints): the numbers of the wells
## say what the lines in words say, every state has its words and its page in «Книга знаний», and all of it fits in the
## panel it is told in.

const BodyState := preload("res://src/client/ui/character/body_state.gd")
const SkillEffects := preload("res://src/client/ui/character/skill_effects.gd")
const PersonHints := preload("res://src/client/ui/character/person_hints.gd")
const PersonEffects := preload("res://src/client/ui/character/person_effects.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const KnowledgeBook := preload("res://src/client/ui/book/knowledge_book.gd")
const InventoryWindow := preload("res://src/client/ui/bag/inventory_window.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Schema := preload("res://src/shared/content/content_schema.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const TapWell := preload("res://src/client/ui/kit/tap_well.gd")

## The lines of words the panel has upright: with no wells (a state), and under one line of them (most skills).
const LINES_ALONE := 5
const LINES_UNDER := 2
## The room for a chip beside the figure on a phone's side, less the bar of its list.
const COLUMN := 110.0


## What of the game the hints look at.
class Game:
	var character := Survivor.new()
	var workshop := Shop.new()


class Shop:
	var knowledge := Knowledge.new()


func run() -> void:
	_test_facts()
	_test_skill()
	_test_next()
	_test_words()
	_test_states()
	_test_pages()
	_test_chips()
	_test_tap_well()


## The width of the panel's words upright.
static func _wide() -> float:
	return InventoryWindow._width(InventoryWindow.SLOT) - 2.0 * UiStyle.WELL_PAD


## A skill set with every skill at `level`, the best level it had `best`.
static func _skilled(skills, level: int, best := 0) -> void:
	var at := func(n: int) -> Dictionary:
		var out := {}
		for sk: Dictionary in Skills.ALL:
			if n > 0:
				out[sk.id] = Skills.need(sk, mini(n, sk.levels)) + 0.01
		return out
	skills.from_dict({"points": at.call(level), "best": at.call(best), "known": Skills.BY_ID.keys()})


## Each effect of each skill at each level has a picture, a caption, a number and a line in words that names that number;
## the lines are those facts one under another.
func _test_facts() -> void:
	var bad := []
	var told := 0
	for sk: Dictionary in Skills.ALL:
		for level in int(sk.levels) + 1:
			var facts := SkillEffects.facts(sk, level)
			told += facts.size()
			for f: Array in facts:
				var digits := ""
				for c: String in f[2]:
					digits += c if c in "0123456789." else ""
				digits = digits.trim_suffix(".")
				if Lang.t(f[1]) in ["", f[1]] or digits == "" or not digits in f[3] or not f[3].begins_with("\n"):
					bad.append([sk.id, level, f.slice(1)])
			var groups := SkillEffects.groups(sk, level)
			if groups.size() != facts.size() or "\n" + "\n".join(groups.map(func(g: Array) -> String: return g[1][0][3])) != SkillEffects.lines(sk, level) and not facts.is_empty():
				bad.append([sk.id, level, "groups"])
	_check(bad.is_empty() and told > 100, "the wells say what the lines say (%d of them): %s" % [told, bad.slice(0, 5)])
	var chop := Skills.of_role("chop")
	var set := SkillSet.new()
	_skilled(set, 5)
	var by := {}
	for f: Array in SkillEffects.facts(chop, 5):
		by[f[1]] = f[2]
	_check(by["[skill_speed]"] == "+%d%%" % roundi((set.boost("chop") - 1.0) * 100.0) and by["[skill_yield]"] == "%d%%" % roundi(set.extra_chance("chop") * 100.0) \
			and by["[skill_effort]"] == "-%d%%" % roundi((1.0 - set.effort("chop")) * 100.0),
		"the numbers are those the rules use: %s, boost %.2f, effort %.2f, extra %.2f" % [by, set.boost("chop"), set.effort("chop"), set.extra_chance("chop")])


## The hint of a skill: its level and the way to the next, the last level, one that faded, one fading, a mastery.
func _test_skill() -> void:
	var game := Game.new()
	var skills = game.character.skills
	var chop := Skills.of_role("chop")
	_skilled(skills, 3)
	skills.points[chop.id] = lerpf(Skills.need(chop, 3), Skills.need(chop, 4), 0.5)
	var h := PersonHints.skill(game, chop)
	_check(h.side == [Lang.f("[level_of]", [3, chop.levels]), Lang.f("[to_the_next_level]", [50])] and h.words.is_empty(), "level 3, half the way: %s" % [h.side])
	_check(h.page == ["guide", KnowledgeBook.SKILL_ROW + chop.id], "its page is the skill's in the book: %s" % [h.page])
	skills.idle[chop.id] = float(chop.fade_after) + 1.0
	h = PersonHints.skill(game, chop)
	_check(h.words == [Lang.t("[fading_unused]").strip_edges()], "unused for long, it fades: %s" % [h.words])
	_skilled(skills, 3, 5)
	h = PersonHints.skill(game, chop)
	_check(h.side[1] == Lang.f("[faded_was_n]", [5]) and h.words.is_empty() and PersonHints.fading(skills, chop) == Lang.f("[best_level_n]", [5]).strip_edges(),
		"faded, it says so by the level, its bar's hint in full: %s, %s" % [h.side, PersonHints.fading(skills, chop)])
	_skilled(skills, 10)
	h = PersonHints.skill(game, chop)
	_check(h.side[1] == Lang.t("[the_highest_level]") and h.next.is_empty(), "at the top there is no next level: %s" % [h.side])
	for sk: Dictionary in Skills.ALL.filter(func(s: Dictionary) -> bool: return Skills.is_hand(s)):
		_skilled(skills, 1)
		var one: Array = PersonHints.skill(game, sk).words
		_skilled(skills, 0)
		_check(one.size() == 1 and PersonHints.skill(game, sk).words.is_empty(), "a mastery names the hallmark it puts, none before the first: %s %s" % [sk.id, one])


## What the next level opens: by name what the things seen would open and the ready blueprints, the rest by number.
func _test_next() -> void:
	var knows := Knowledge.new()
	knows.skills = SkillSet.new()
	var cook := Skills.of_role("cook")
	var opens := PersonHints.next_opens(cook, 2, knows)
	var due := Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return Crafting.skill_role(r) == "cook" and int(r.get("level", 0)) == 2 and Crafting.possible(r))
	_check(opens == [[], due.size(), due.size()] and due.size() > 1, "with nothing seen only how many: %s" % [opens])
	_check(PersonHints.next_line(opens) == Lang.f("[next_level_opens_n]", [due.size()]).strip_edges(), "in words: %s" % PersonHints.next_line(opens))
	# All seen: by name, no more than asked.
	for id: String in Items.IDS:
		knows.seen[id] = true
	opens = PersonHints.next_opens(cook, 2, knows)
	var one := PersonHints.next_line(opens, 1)
	_check(opens[0].size() > 1 and opens[1] == due.size() and opens[0][0] in one and not opens[0][1] in one and one.ends_with(Lang.f("[and_n_more]", [opens[1] - 1])),
		"with the things seen by name: %s" % one)
	_check(PersonHints.next_opens(cook, int(cook.levels) + 1, knows).is_empty() and PersonHints.next_line([]) == "", "past the last level nothing")
	# The building skill opens ready blueprints too; a number alone never calls them recipes.
	var build := Skills.of_role("build")
	var plans := 0
	for n in range(1, int(build.levels) + 1):
		var at := PersonHints.next_opens(build, n, Knowledge.new())
		if at.is_empty() or at[0].is_empty():
			continue
		plans += at[0].size()
		_check(at[1] == at[0].size() + at[2] and PersonHints.next_line(at, 0) == (Lang.f("[next_level_opens_n]", [at[2]]).strip_edges() if at[2] > 0 else ""),
			"level %d of building: %s" % [n, at])
	_check(plans > 10, "the ready blueprints are named: %d" % plans)


## The words of a hint: what it says of its own is told first, the rest as there is room for, the description whole where
## it fits and by its first sentence where not, on top.
func _test_words() -> void:
	var h := {"words": ["one"], "next": [["Lamp", "A very long name of a thing made of many parts", "Boat"], 5, 5], "about": "First. Second and last."}
	var most := PersonHints.words(h, 340.0, 9)
	_check(most.begins_with("First. Second and last.\none\n") and "Boat" in most, "with room, all of it: %s" % most)
	_check(PersonHints.words(h, 340.0, 1) == "one", "with room for a line, its own words: %s" % PersonHints.words(h, 340.0, 1))
	var few := PersonHints.words(h, 340.0, 2)
	_check(few.begins_with("one\n") and "Lamp" in few and not "Boat" in few, "with two, fewer names of what the next level opens: %s" % few)
	h.next = []
	h.about = "First. " + "Second and very long. ".repeat(20)
	_check(PersonHints.words(h, 340.0, 2) == "First.\none", "a long description by its first sentence: %s" % PersonHints.words(h, 340.0, 2))
	_check(PersonHints.words(h, 340.0, 0) == "", "no room, no words")
	# What a skill says of its own always fits under its wells, in the languages the game is written in.
	for code: String in ["en", "ru"]:
		Lang.use(code)
		var game := Game.new()
		_skilled(game.character.skills, 2)
		for sk: Dictionary in Skills.ALL:
			game.character.skills.idle[sk.id] = float(sk.fade_after) + 1.0
			var hint := PersonHints.skill(game, sk)
			var text := PersonHints.words(hint, _wide(), LINES_UNDER)
			_check(hint.words.all(func(w: String) -> bool: return w in text), "%s: %s fits: %s of %s" % [code, sk.id, text, hint.words])


## A character with everything the list of states knows of, some of it told by another: two make all KEYS.
func _states() -> Array:
	var ill := Survivor.new()
	var v = ill.vitals
	v.extra = 20.0
	v.extra_time = 90.0
	v.mending = 30.0
	v.mend_rate = 0.5
	v.tea_heat = 5.0
	v.tea_heat_time = 61.0
	v.vigor = 0.4
	v.vigor_time = 30.0
	v.rested = 100.0
	v.table = 200.0
	v.table_dishes = 3
	v.calm = 10.0
	v.masked = 10.0
	v.visions = 10.0
	v.spores = 10.0
	v.sway = 10.0
	v.sick = 100.0
	v.cold_sick = 100.0
	v.satiety = 0.0
	v.water = 0.0
	v.energy = 0.0
	v.stamina = 0.0
	v.warmth = 0.0
	v.wet = 0.7
	ill.walk_toil = 0.3
	ill.sources = {"warm": "plants:thyme_tea", "gold": "animals:roasted_meat", "fireside": "", "bath": "rest"}
	ill.felt = [-20.0, 12.0, 8.0, true, -12.0, false, 9.0]
	ill.give("resources:stone", 400)
	var fine := Survivor.new()
	fine.vitals.satiety = Vitals.MAX
	fine.vitals.water = Vitals.MAX
	fine.vitals.warmth = 50.0
	fine.vitals.asleep = true
	fine.vitals.table_dishes = 1
	fine.vitals.damp = 100.0
	fine.felt = [18.0, 0.0, 0.0, false, 20.0, true, 0.0]
	return [ill, fine]


## Every state has a name, says what it does, and all it says fits in the panel upright; between them there is every key.
func _test_states() -> void:
	for code: String in ["en", "ru"]:
		Lang.use(code)
		var keys := {}
		for who in _states():
			var here := {}
			for s: Dictionary in BodyState.list(who):
				_check(s.key in BodyState.KEYS and not here.has(s.key), "%s: a key of its own: %s" % [code, s.key])
				here[s.key] = true
				keys[s.key] = true
				_check(not Lang.t(s.name) in ["", s.name] and not s.does.is_empty() and s.does.all(func(l: String) -> bool: return l != "" and not "[" in l and not "%d" in l and not "%s" in l),
					"%s: %s has a name and says what it does: %s" % [code, s.key, s.does])
				_check(s.tip.begins_with(Lang.t(s.name) + "\n" + s.does[0]) and s.tip.ends_with(s.left), "%s: the hint of its chip: %s" % [code, s.tip])
				var game := Game.new()
				game.character = who
				var h := PersonHints.state(game, s)
				var text := PersonHints.words(h, _wide(), LINES_ALONE)
				_check(h.words.all(func(w: String) -> bool: return w in text), "%s: all of %s fits: %s" % [code, s.key, h.words])
				_check(h.side.size() <= 2 and (s.left == "") == h.side.is_empty(), "%s: how long, in two lines at most: %s" % [code, h.side])
		_check(keys.size() == BodyState.KEYS.size(), "%s: every state there is: without %s" % [code, BodyState.KEYS.filter(func(k: String) -> bool: return not keys.has(k))])


## The page a state leads to: the card of what gave it, once had, else the narrowest article open that names it.
func _test_pages() -> void:
	var named: Array = Schema.SCHEMAS.guide.states.values
	_check(named == BodyState.KEYS, "an article may name every state, and nothing else: %s" % [named])
	var explained := {}
	for r: Dictionary in Content.records("guide"):
		for k: String in r.states:
			explained[k] = true
	_check(explained.size() == BodyState.KEYS.size(), "every state has an article: without %s" % [BodyState.KEYS.filter(func(k: String) -> bool: return not explained.has(k))])
	var game := Game.new()
	var knows = game.workshop.knowledge
	var state := func(key: String, from := "") -> Dictionary:
		return BodyState.state(key, BodyState.GOOD, null, "", "[fx_fire]", ["it does"], 0.0, from)
	_check(PersonHints.state(game, state.call("food")).page == ["guide", "core:hunger"], "hunger's article is open from the start")
	_check(PersonHints.state(game, state.call("ill")).page.is_empty(), "nobody was ill yet: no page")
	knows.events.ill = true
	_check(PersonHints.state(game, state.call("ill")).page == ["guide", "core:illness"], "once ill, the article on illness")
	_check(PersonHints.state(game, state.call("fire")).page == ["guide", "core:cold"], "a fire not made yet: the article on the cold")
	knows.events.campfire = true
	_check(PersonHints.state(game, state.call("fire")).page == ["guide", "core:campfire"], "then the narrower one, on the campfire")
	var tea: Dictionary = state.call("warm", "plants:thyme_tea")
	_check(PersonHints.state(game, tea).page == ["guide", "core:cold"], "a tea never had has no card")
	knows.seen["plants:thyme_tea"] = true
	_check(PersonHints.state(game, tea).page == ["item", "plants:thyme_tea"], "one had leads to its card")
	_check(PersonHints.state(game, tea).words[-1] == Lang.f("[came_from_s]", [Lang.t(Items.title("plants:thyme_tea"))]), "and is named: %s" % [PersonHints.state(game, tea).words])
	_check(PersonHints.SKILL_PAGE == KnowledgeBook.SKILL_ROW and BookMarks.page("item", "a:b") == "a:b" and BookMarks.page("guide", "a:b") == "g:a:b" \
			and BookMarks.page("plant", "a:b") == "", "the pages by their marks")


## The chips of the states: the one chosen is lit till another is or it is over, a tap says which.
func _test_chips() -> void:
	var strip := PersonEffects.new(null)
	var list := BodyState.list(_states()[1])
	strip.show_list(list)
	strip._ready()
	var asked := []
	strip.picked.connect(func(key: String) -> void: asked.append(key))
	strip.chip("food").tapped.emit()
	_check(asked == ["food"] and strip.state("food").key == "food" and strip.state("gold").is_empty() and strip.chip("gold") == null, "a tap says which: %s" % [asked])
	var edge := func(key: String) -> StyleBox: return strip.chip(key).get_theme_stylebox("panel")
	strip.chosen = "food"
	_check(edge.call("food") == strip._lit and edge.call("feel") != strip._lit, "the one chosen is lit")
	strip.show_list(list.filter(func(s: Dictionary) -> bool: return s.key != "sleep"))
	_check(edge.call("food") == strip._lit, "it stays lit as another before it is over")
	strip.chosen = ""
	_check(edge.call("food") != strip._lit, "let go, it is not")
	strip.free()
	# None is wider than its column on a phone's side: a longer word would widen the window the moment that state comes.
	var few := Survivor.new()
	few.vitals.satiety = 10.0
	few.vitals.water = 10.0
	few.vitals.energy = 10.0
	for code: String in ["en", "ru"]:
		Lang.use(code)
		for who in _states() + [few]:
			for s: Dictionary in BodyState.list(who):
				var wide := 2.0 * PersonEffects.PAD + PersonEffects.ICON + 3.0 + UiStyle.text_width(s.letters)
				_check(wide <= COLUMN, "%s: the chip «%s» fits: %s" % [code, s.letters, wide])


## A well that answers a tap: as the finger lifts over it, not one that lifts elsewhere, was forgotten, or is another's.
func _test_tap_well() -> void:
	var well := TapWell.new()
	well.size = Vector2(20, 10)
	var taps := [0]
	well.tapped.connect(func() -> void: taps[0] += 1)
	var touch := func(finger: int, down: bool, at: Vector2) -> void:
		well._press(finger, down, at)
	touch.call(0, true, Vector2(5, 5))
	_check(taps[0] == 0, "nothing as it goes down")
	touch.call(0, false, Vector2(6, 5))
	_check(taps[0] == 1, "a tap as it lifts")
	touch.call(0, true, Vector2(5, 5))
	touch.call(0, false, Vector2(50, 5))
	touch.call(1, true, Vector2(5, 5))
	touch.call(0, false, Vector2(5, 5))
	well.cancel_tap()
	touch.call(1, false, Vector2(5, 5))
	_check(taps[0] == 1, "none lifted off it, of another finger, or forgotten for its hint: %d" % taps[0])
	touch.call(0, true, Vector2(-1, 5))
	touch.call(0, false, Vector2(-1, 5))
	_check(taps[0] == 2 and not well._has_point(Vector2(-2, 5)), "half the gap beside it is its own: %d" % taps[0])
	well.free()
