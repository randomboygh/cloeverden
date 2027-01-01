extends RefCounted
## The names of the loaded records against the naming rules: for the validator, the reports and the tests, so the game
## neither loads nor runs it.

const Content := preload("res://src/shared/content/content.gd")


## Names against the rules of docs/specifications/BUNDLE_SYSTEM.md (section 3), as warnings,
## never failing the validator: a recipe is named after what it makes, or `<item>_from_<what it needs>`
## (used up or kept, a pot; or the group of its `any`) when the item has more recipes; a tool `<material>_<thing>`; ore `<metal>_ore`; a tag
## is a lowercase word, and one only one record has is likely a slip.
static func warnings() -> PackedStringArray:
	var out := PackedStringArray()
	var bare := {}
	for r in Content.records("recipes"):
		if r.main != "" and not r.any.has(r.main):
			out.append("recipes: `%s`.main: `%s` is not a group of its `any`" % [r.id, r.main])
		var name: String = r.id.get_slice(":", 1)
		var item: String = r.makes.get_slice(":", 1)
		if name == item:
			if bare.has(r.makes):
				out.append("recipes: `%s` and `%s` both make `%s` by its name; name the other `%s_from_<what it needs>`"
					% [bare[r.makes], r.id, r.makes, item])
			bare[r.makes] = r.id
		elif not name.begins_with(item + "_from_"):
			out.append("recipes: `%s` makes `%s`: name it `%s`, or `%s_from_<what it needs>`" % [r.id, r.makes, item, item])
		elif not (r.needs.keys() + r.tools + r.any.keys()).any(func(n: String) -> bool: return n.get_slice(":", 1) == name.trim_prefix(item + "_from_")):
			out.append("recipes: `%s`: `%s` is not among what it needs" % [r.id, name.trim_prefix(item + "_from_")])
	for r in Content.records("items"):
		# A tool that never wears (a vessel: the clay pot, the crucible) has no tiers of material.
		if r.tool != "none" and int(r.get("durability", 0)) > 0 and not "_" in r.id.get_slice(":", 1):
			out.append("items: `%s`: a tool is named `<material>_<thing>`, like `stone_axe`" % r.id)
	for r in Content.records("materials"):
		if r.role == "ore" and not r.id.ends_with("_ore"):
			out.append("materials: `%s`: ore is named `<metal>_ore`" % r.id)
	var tagged := {}
	for kind in Content.SCHEMAS:
		for r in Content.records(kind):
			for t in r.tags:
				if not t.is_valid_ascii_identifier() or t != t.to_lower():
					out.append("%s: `%s`: the tag `%s` is not a lowercase word" % [kind, r.id, t])
				tagged[t] = tagged.get(t, []) + ["%s `%s`" % [kind, r.id]]
	for t in tagged:
		if tagged[t].size() == 1:
			out.append("%s: the tag `%s` is on nothing else" % [tagged[t][0], t])
	return out
