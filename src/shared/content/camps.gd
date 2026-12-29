extends RefCounted
## The camps a traveller left (decision 226, backlog 2о item 10), read from `content/*/data/camps.yaml` (see Content): what
## stands in one, in which lands, how far from the world's start and how seldom. Where and when one comes is the server's
## (src/shared/game/placed/camps.gd).

const Content := preload("res://src/shared/content/content.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")

## The camps loaded.
static var ALL: Array = []


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	ALL = Content.records("camps").duplicate()


## The camps on dry land, and the sunken boats (`water`, Wrecks).
static func on_land() -> Array:
	return ALL.filter(func(r: Dictionary) -> bool: return r.water.is_empty())


static func sunken() -> Array:
	return ALL.filter(func(r: Dictionary) -> bool: return not r.water.is_empty())


## The camps of land `biome` (its number).
static func of_land(biome: int) -> Array:
	if biome < 0 or biome >= Biomes.IDS.size():
		return []
	var id: String = Biomes.IDS[biome]
	return ALL.filter(func(r: Dictionary) -> bool: return id in r.biomes)


## What is wrong with the records: a thing that is not set down in the world, one outside the ground of its camp, more kinds
## of things in the chest than there are.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for r: Dictionary in ALL:
		for t: Dictionary in r.things:
			if Items.get_item(t.item).get("prop", "none") == "none":
				out.append("camps: `%s` sets down `%s`, which is not a thing of the world (an item with a prop)" % [r.id, t.item])
			if t.at[0] < 0 or t.at[1] < 0 or t.at[0] + 2 > r.size[0] or t.at[1] + 2 > r.size[1]:
				out.append("camps: `%s` sets `%s` down outside its `size`" % [r.id, t.item])
		if not r.water.is_empty():
			if r.size[0] != r.size[1]:
				out.append("camps: `%s` lies in the water, so its `size` is a square" % r.id)
			if r.deep[0] > r.deep[1]:
				out.append("camps: `%s` lies `deep` from %d to %d cells" % [r.id, r.deep[0], r.deep[1]])
			if not r.cells.is_empty() or not r.lies.is_empty() or r.note != "":
				out.append("camps: `%s` lies in the water: no `cells`, `lies` or `note`" % r.id)
		for c: Dictionary in r.cells:
			if Mat.index(c.block) < 0:
				out.append("camps: `%s` is built of `%s`, which is no material" % [r.id, c.block])
			for k in 3:
				if c.from[k] < 0 or c.to[k] < c.from[k] or c.to[k] >= [r.size[0], 8, r.size[1]][k]:
					out.append("camps: `%s` has cells outside its `size`: %s to %s" % [r.id, c.from, c.to])
					break
		if r.loot_count[0] > r.loot_count[1] or r.loot_count[1] > maxi(r.loot.size(), 1):
			out.append("camps: `%s` has %s kinds of things in its chest of %d" % [r.id, r.loot_count, r.loot.size()])
	return out
