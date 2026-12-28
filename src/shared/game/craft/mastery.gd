extends RefCounted
## Mastery of a kind of thing (backlog 2х item 9): the more things of a kind a character has made, the better the
## next ones come out. A kind (KINDS) is a skill of the group `hand` (Skills, content/core/data/skills.yaml): it has
## points and levels as the skills of the works have and is kept, sent and told with them (SkillSet), but it makes no
## work faster, never fades and adds no land (SkillSet.total). Only what carries its maker's name counts (Marks):
## tools that wear, weapons, clothes and bags, ornaments, furniture and instruments (`kind_of`).
##
## Each level makes a new thing of the kind better by an even share of the record's `quality` (`bonus`), on top of what its
## materials, the skill and the station gave (Quality.mastered): past Quality.MAX it is a masterpiece. The level is
## the metal of the hallmark beside the maker's name (`hallmark`, Marks).

const Items := preload("res://src/shared/content/items.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")

## The kinds of things, the roles of their skills.
const KINDS := ["tools", "arms", "clothes", "ornaments", "furniture"]
## The classes of tools that are weapons, and the places on the body ornaments are worn in.
const WEAPONS := ["sword", "spear", "bow", "sling"]
const ORNAMENTS := ["neck", "wrists", "ornament"]
## The points one work gives: 1, and this much more for each level its recipe asks for (a steel axe is
## worth more than a stone one), by the share the skill of the work got them (SkillSet.gain_recipe).
const PER_LEVEL := 0.25


## The kind of thing `id` is (KINDS), "" for a thing no hand masters.
static func kind_of(id: String) -> String:
	if not Marks.marked(id):
		return ""
	var item := Items.get_item(id)
	match Items.category(id):
		"furniture", "music":
			return "furniture"
		"gear":
			# What warms is clothes wherever it is worn: a scarf goes on the neck, where the beads do.
			return "ornaments" if Items.wear_on(id) in ORNAMENTS and item.get("warmth", 0.0) <= 0.0 else "clothes"
	# A vessel of clay is a tool to the recipes, and never wears.
	if int(item.get("durability", 0)) <= 0:
		return ""
	return "arms" if item.get("tool", "") in WEAPONS else "tools"


## The thing whose picture stands for mastery `s` (a record of Skills of the group `hand`): the one its record names, in a
## world without it the first of the kind there is; "" where nothing of the kind is.
static func sample(s: Dictionary) -> String:
	if not Items.get_item(s.item).is_empty():
		return s.item
	for id: String in Items.IDS:
		if kind_of(id) == s.role:
			return id
	return ""


## The points recipe `r` teaches the hand, not made just before.
static func points_of(r: Dictionary) -> float:
	return 1.0 + PER_LEVEL * int(r.get("level", 0))


## Recipe `r` was made: the hand of skills `sk` learns the kind of thing it makes; `share` of the points a
## work gives is what the same thing made again and again leaves (SkillSet.gain_recipe).
static func learn(sk, r: Dictionary, share: float) -> void:
	var kind := kind_of(r.makes)
	if kind != "":
		sk.gain(kind, points_of(r) * share)


## How much better thing `id` comes out by the hand of skills `sk` (null for none), points of quality.
static func bonus(sk, id: String) -> int:
	var kind := kind_of(id) if sk != null else ""
	return 0 if kind == "" else roundi(sk.quality_most(kind) * sk.share_of(kind))


## The hallmark the hand of skills `sk` (null for none) puts on thing `id`: 0 for none, 1..Marks.HALLMARKS.
static func hallmark(sk, id: String) -> int:
	var kind := kind_of(id) if sk != null else ""
	return 0 if kind == "" else ceili(sk.share_of(kind) * Marks.HALLMARKS)


## The signature `who` leaves on thing `id` they make: their name and the hallmark of their hand (Marks).
static func signature(who, id: String) -> String:
	return Marks.signature(Marks.name_of(who), hallmark(who.get("skills"), id))
