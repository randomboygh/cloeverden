extends RefCounted
## The kinds of products a pot takes (Dishes, decision 401): what one handful of the kind makes of its own satiety
## (`food` times it) and what it adds to a bowl: health, golden health, energy, warmth, thirst quenched. Its `taste`
## decides with the others' which dish it is; `order`: the dish is named and shown by the kind that comes first.
const FIELDS := {
	"order": {"type": "int", "min": 0, "default": 0},
	"food": {"type": "float", "min": 0.0, "max": 10.0, "default": 1.0},
	"heal": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
	"fortify": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
	"wakes": {"type": "float", "min": 0.0, "max": 50.0, "default": 0.0},
	"warms": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	"drink": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
	"taste": {"type": "enum", "values": ["plain", "sweet", "savory"], "default": "plain"},
	"look": {"type": "enum", "values": ["meat", "fish", "root", "round", "head", "cap", "berries", "honey", "ears", "milk"], "default": "round"},
	"color": {"type": "color", "default": "#c08040"},
}
