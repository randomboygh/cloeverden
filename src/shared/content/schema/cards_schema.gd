extends RefCounted
## The collectible cards (Cards, decision 253): a picture of a place, a beast, a trade, a deed, put together of parts
## got for what the card is about (Album, CardDeeds). `category` is the shelf of the album it stands on, `order` its
## place there; `picture` a PNG in the bundle's folder with the scene, its relief and what stands out of it side by
## side (tools/art/cards/README.md; one the size of its first part lies flat behind the frame), `mini` the same in a few
## points (CardMini), `description` a line under it. Every deed of `ways` gives `parts` of it: what happened (`event`,
## CardDeeds) and with what: one of the records or a `word` (a kind of weather, of place, of road; "" with no record is
## any). The first deed of a day gives all its parts, the next ones one each, no more than `most` a day. A card none of
## whose ways is left (the bundle of its beast is off) is not in the album. A card with `of` in place of `ways` is what
## that thing of a collection looks like (Cards.COLLECTIONS): nothing is put together, the thing itself is the card;
## `sign` is a sign other than its shelf's (the antlers of a beast's trophy beside the fish);
## `gloss` and `sheen` are how it shines and how its colours change as the card turns.
const FIELDS := {
	"category": {"type": "enum", "values": ["place", "sky", "beast", "craft", "fight", "road", "build", "food", "find", "crew",
		"trophy", "insect", "curio"]},
	"sign": {"type": "enum", "values": ["", "hunt"], "default": ""},
	"order": {"type": "int", "min": 0, "default": 100},
	"of": {"type": "ref:items", "soft": true, "default": "", "rel": "earned_by"},
	"size": {"type": "list", "of": "float", "len": 2, "min": 0.0, "default": []},
	"unit": {"type": "enum", "values": ["", "g", "kg", "mm", "cm", "m", "ct"], "default": ""},
	"gloss": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"sheen": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"picture": {"type": "string", "default": ""},
	"mini": {"type": "string", "default": ""},
	"most": {"type": "int", "min": 1, "max": 256, "default": 5},
	"ways": {"type": "entries", "default": [], "fields": {
		"event": {"type": "enum", "values": ["land", "weather", "sky", "phenomenon", "near", "killed", "tamed", "bitten",
			"made", "station", "gathered", "fished", "harvest", "giant", "crossing", "found", "caught", "road",
			"weapon", "duel", "training", "built", "blocks", "fire", "crew", "trade", "music", "whale"]},
		"parts": {"type": "int", "min": 1, "max": 128, "default": 2},
		"word": {"type": "string", "default": ""},
		"biome": {"type": "ref:biomes", "soft": true, "default": "", "rel": "earned_by"},
		"creature": {"type": "ref:creatures", "soft": true, "default": "", "rel": "earned_by"},
		"item": {"type": "ref:items", "soft": true, "default": "", "rel": "earned_by"},
		"plant": {"type": "ref:plants", "soft": true, "default": "", "rel": "earned_by"},
		"tree": {"type": "ref:trees", "soft": true, "default": "", "rel": "earned_by"},
		"phenomenon": {"type": "ref:phenomena", "soft": true, "default": "", "rel": "earned_by"},
		"blueprint": {"type": "ref:blueprints", "soft": true, "default": "", "rel": "earned_by"},
	}},
}
