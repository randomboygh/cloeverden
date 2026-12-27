extends RefCounted
## A name made up for a player who has none yet (the owner's ask, 2026-12-27): the first page of a character
## (CharacterPage) opens with one that suits its look, and gives another with a look at random, till the player types
## their own. The names are the language's (`[names_…]`, words with commas between).

const Lang := preload("res://src/shared/content/lang.gd")
const Looks := preload("res://src/shared/content/looks.gd")

const LISTS := {"women": "[names_women]", "men": "[names_men]"}
const ANY := "[names_any]"


## The list look `looks` (Looks) goes by (player.yaml `looks` names), else names for anyone.
static func list_for(looks: Dictionary) -> String:
	var signs: Dictionary = Looks.data().get("names", {})
	for list: String in signs:
		for field: String in signs[list]:
			var told: Variant = signs[list][field]
			var option := str(looks.get(field, ""))
			if option != "" and (option in told if told is Array else true):
				return LISTS.get(list, ANY)
	return ANY


## A name of list `list`, another than `was`.
static func pick(list: String, was := "") -> String:
	var all := Array(Lang.t(list).split(",", false)).map(func(n: String) -> String: return n.strip_edges())
	all.erase(was)
	return all.pick_random() if not all.is_empty() else ""
