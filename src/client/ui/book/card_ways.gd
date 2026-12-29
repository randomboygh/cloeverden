extends RefCounted
## What the parts of a collectible card are got for, in words (the page of a card in the album, AlbumCard): a line for
## each kind of deed among its `ways`, the things it is done with named in it, and how many parts the first such deed of
## a day brings.

const Lang := preload("res://src/shared/content/lang.gd")
const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const CardDeeds := preload("res://src/shared/game/player/card_deeds.gd")

## The line of each deed done with a thing, named in it.
const LINES := {"land": "[card_way_land_s]", "weather": "[card_way_weather_s]", "phenomenon": "[card_way_phenomenon_s]",
	"near": "[card_way_near_s]", "killed": "[card_way_killed_s]", "tamed": "[card_way_tamed_s]",
	"bitten": "[card_way_bitten_s]", "made": "[card_way_made_s]", "station": "[card_way_station_s]",
	"gathered": "[card_way_gathered_s]", "fished": "[card_way_fished_s]", "found": "[card_way_found_s]",
	"caught": "[card_way_caught_s]", "training": "[card_way_training_s]", "built": "[card_way_built_s]"}
## Those told by a word: the word's own line.
const WORDS := {
	"rainbow": "[card_way_rainbow]", "ground_fog": "[card_way_ground_fog]", "leaf_fall": "[card_way_leaf_fall]",
	"aurora": "[card_way_aurora]", "fireflies": "[card_way_fireflies]", "wildfire": "[card_way_wildfire]",
	"walk": "[card_way_walk]", "night": "[card_way_night]", "rain": "[card_way_rain]", "snow": "[card_way_snow]",
	"ice": "[card_way_ice]", "swim": "[card_way_swim]", "boat": "[card_way_boat]", "raft": "[card_way_raft]",
	"climb": "[card_way_climb]", "ride": "[card_way_ride]", "under": "[card_way_under]", "heights": "[card_way_heights]",
	"bow": "[card_way_bow]", "spear": "[card_way_spear]", "sword": "[card_way_sword]", "trophy": "[card_way_trophy]"}
## Those done with nothing in particular.
const PLAIN := {"duel": "[card_way_duel]", "blocks": "[card_way_blocks_s]", "harvest": "[card_way_harvest]",
	"giant": "[card_way_giant]", "crossing": "[card_way_crossing]", "fire": "[card_way_fire]", "crew": "[card_way_crew]",
	"trade": "[card_way_trade]", "music": "[card_way_music]", "whale": "[card_way_whale]"}
## The kind of records each field of a way names one of (Cards.SUBJECTS), but the things of the bag.
const KINDS := {"biome": "biomes", "creature": "creatures", "plant": "plants", "tree": "trees", "phenomenon": "phenomena",
	"blueprint": "blueprints"}
## How many things a line names at most.
const NAMES := 5


## The lines of card `card` (a record), in the order of its ways: [text, parts] each.
static func of(card: Dictionary) -> Array:
	var out := []
	var by := {}
	for w: Dictionary in card.get("ways", []):
		var parts := int(w.get("parts", 2))
		if PLAIN.has(w.event):
			out.append([Lang.t(PLAIN[w.event]) if w.event != "blocks" else Lang.f(PLAIN.blocks, [str(CardDeeds.BLOCKS)]), parts])
			continue
		if w.event != "weather" and WORDS.has(w.get("word", "")):
			out.append([Lang.t(WORDS[w.word]), parts])
			continue
		if not LINES.has(w.event):
			continue
		var key := "%s %d" % [w.event, parts]
		if not by.has(key):
			by[key] = []
			out.append([w.event, parts, by[key]])
		var title := Lang.t(name_of(w))
		if title != "" and not title in by[key]:
			by[key].append(title)
	return out.map(func(l: Array) -> Array:
		if l.size() < 3:
			return l
		var names: Array = l[2] if l[2].size() <= NAMES else l[2].slice(0, NAMES) + ["…"]
		return [Lang.f(LINES[l[0]], [", ".join(names)]), l[1]])


## What way `w` names, a key.
static func name_of(w: Dictionary) -> String:
	if w.event == "weather":
		for r: Dictionary in Clock.WEATHERS:
			if r.id == w.get("word", ""):
				return r.name
		return ""
	if w.get("item", "") != "":
		return Items.title(w.item)
	for f: String in KINDS:
		if w.get(f, "") != "":
			return str(Content.find(KINDS[f], w[f]).get("title", ""))
	return ""
