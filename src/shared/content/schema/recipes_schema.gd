extends RefCounted
## What a recipe makes and its by-products (`also`, each with its chance, decided by the
## job: Crafting.outputs), what it uses up (`needs`), its station (`at`, or one that serves
## it), the classes of tools in the bag, not used up (`tools`, one of each, worn by `wear`
## swings an item when wear is on; a vessel such as the clay pot, class `pot`, has no
## `durability` and never wears), what
## kind of work it is for the graph and the reports (`process`) and its time.
const FIELDS := {
	"makes": {"type": "ref:items", "rel": "produces"},
	"count": {"type": "int", "min": 1, "default": 1},
	"also": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "rel": "produces"},
		"count": {"type": "int", "min": 1, "default": 1},
		"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	}},
	# Used up when the work is queued; with `any` at least one of the two (Crafting.check).
	"needs": {"type": "amounts", "of": "ref:items", "default": {}, "rel": "consumes"},
	# Used up as `needs` is, but of any items of a group (an item's `groups`): {fish: 2} takes two fish of
	# any kind, mixed too (Crafting.take); one recipe for all instead of one for each kind.
	"any": {"type": "amounts", "of": "word", "default": {}},
	# The group of `any` it is made of above all, where that is not the first of `needs`: what is laid into a
	# station that works by itself (Crafting.main_need): the fish of a roasted one, not the branch it is roasted on.
	"main": {"type": "word", "default": ""},
	# A vessel of water made from vessels of water (Items.holds: sea water boiled into
	# fresh) holds what they held less this share, boiled off (Crafting.water_out).
	"boils_off": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"at": {"type": "ref:items", "default": "", "rel": "requires_station"},
	"tools": {"type": "list", "of": "word", "default": []},
	"wear": {"type": "int", "min": 0, "default": 0},
	"process": {"type": "enum", "values": ["craft", "refine", "smelt", "cook"], "default": "craft"},
	# The seasons it can be made in (Crafting.in_season); none listed: all year.
	"seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
	"time": {"type": "float", "min": 0.0, "default": 2.0},
	# The best quality (1..100) what it makes can be, whatever its materials (Quality.made).
	"quality_cap": {"type": "int", "min": 1, "max": 100, "default": 100},
	# The level of a skill the recipe opens at (decision 202, Crafting.need_level): the
	# skill of work `skill` (a role of the skills; none: the recipe's own, cooking or the
	# craft, Crafting.skill_role), its best level ever (SkillSet.best_level_of).
	"skill": {"type": "enum", "values": ["", "gather", "chop", "dig", "craft", "smith", "build", "cook", "heal", "hunt", "fish", "swim", "farm"], "default": ""},
	"level": {"type": "int", "min": 0, "max": 20, "default": 0},
}
