extends RefCounted
## The camps a traveller left (Camps, decision 226, backlog 2о item 10): laid far out, once in a long while, ahead of a
## player and out of sight. In which lands (`biomes`), how far from the world's start at least (`far`, cells), how many
## seasons after the last one at least (`rest`). It takes level open ground of `size` [cells east, cells south]: `things`
## stand in it, each at [east, south] of its north-west corner (two by two cells), fires cold; `cells` are blocks from cell
## `from` to cell `to` [east, up, south], as ramps falling to side `ramp` (a quarter turn; -1 whole cubes); `lies` are things
## dropped there. Its chest holds `loot_count` [least, most] of the kinds of `loot`, each up to so many. The `note` (an item
## that is written on) says one of `notes`, signed `author` (keys): it hangs before cell `note_at` [east, up, south], else on
## a trunk near by, else lies in the chest.
## One with `water` (the kinds of water it lies in) is a sunken boat (Wrecks): it takes a level bed under `deep`
## [least, most] cells of water, whatever the land, turned any way; its `size` is a square, its `things` lie in it in
## their order (the boat, then the chest in or by it), and what the chest holds is its item's own `loot`.
const FIELDS := {
	"water": {"type": "list", "of": "enum", "values": ["sea", "lake"], "default": []},
	"deep": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 12, "default": [3, 6]},
	"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
	"far": {"type": "int", "min": 0, "max": 100000, "default": 5000},
	"rest": {"type": "float", "min": 0.0, "max": 100.0, "default": 4.0},
	"size": {"type": "list", "of": "int", "len": 2, "min": 2, "max": 24},
	"things": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "rel": "brings"},
		"at": {"type": "list", "of": "int", "len": 2, "min": 0},
		"turn": {"type": "int", "min": 0, "max": 3, "default": 0},
	}},
	"cells": {"type": "entries", "default": [], "fields": {
		"block": {"type": "ref:materials", "rel": "builds"},
		"from": {"type": "list", "of": "int", "len": 3, "min": 0},
		"to": {"type": "list", "of": "int", "len": 3, "min": 0},
		"ramp": {"type": "int", "min": -1, "max": 3, "default": -1},
	}},
	"lies": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "rel": "brings"},
		"at": {"type": "list", "of": "int", "len": 2, "min": 0},
	}},
	"loot": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "brings"},
	"loot_count": {"type": "list", "of": "int", "len": 2, "min": 0, "max": 16, "default": [0, 0]},
	"note": {"type": "ref:items", "soft": true, "default": "", "rel": "brings"},
	"note_at": {"type": "list", "of": "int", "min": 0, "default": []},
	"notes": {"type": "list", "of": "string", "default": []},
	"author": {"type": "string", "default": ""},
}
