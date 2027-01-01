extends RefCounted
## The fields of `skills` records (content_schema.gd).
const FIELDS := {
	# The picture of its card in the knowledge book (a thing's icon), and how it grows, in
	# words (a key), shown there.
	"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"},
	"grows": {"type": "string", "default": ""},
	# The works; and the kinds of things a hand masters (Mastery.KINDS, group `hand`).
	"role": {"type": "enum", "values": ["gather", "chop", "dig", "craft", "smith", "build", "cook", "heal", "hunt", "fish", "swim", "farm", "endure", "carry",
		"tools", "arms", "clothes", "ornaments", "furniture"]},
	# The other works it grows from and serves, beside `role` (the body: endure, and carry).
	"also": {"type": "list", "of": "enum", "values": ["endure", "carry"], "default": []},
	"order": {"type": "int", "min": 0, "default": 0},
	# The group its bar stands in on the «Character» tab: what is got from the world, what
	# is made, how practised the hand is at a kind of thing (Mastery), the body (PersonPanel.GROUPS).
	"group": {"type": "enum", "values": ["gain", "make", "hand", "body"], "default": "gain"},
	# A skill split off another: a character saved before it was there starts it with the
	# points of the skill of this role (SkillSet.from_dict); "" for none.
	"heir_of": {"type": "enum", "values": ["", "craft", "cook"], "default": ""},
	"levels": {"type": "int", "min": 1, "max": 20, "default": 10},
	"first": {"type": "float", "min": 1.0, "default": 120.0},
	"growth": {"type": "float", "min": 1.0, "max": 4.0, "default": 1.45},
	"speed": {"type": "float", "min": 0.0, "max": 4.0, "default": 1.0},
	"each": {"type": "float", "min": 0.0, "default": 0.0},
	"yield": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"quality": {"type": "float", "min": 0.0, "max": 100.0, "default": 30.0},
	"effort": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.4},
	"might": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.0},
	"stealth": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.0},
	# The share of a shot's misses the skill takes off at the last level (hunting: 0.8).
	"aim": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"care": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.5},
	"health": {"type": "float", "min": 0.0, "max": 200.0, "default": 0.0},
	"carry": {"type": "float", "min": 0.0, "max": 200.0, "default": 0.0},
	# Healing (herbalism): by what share a medicine heals more at the last level (`mend`), and
	# the share of an illness's time left a cure takes off on top of the item's `cures` (`cure`).
	"mend": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.0},
	"cure": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# The share taken off the chance to fall ill from stale or raw food and raw water (`guard`).
	"guard": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.0},
	# How many times more often seeds are found on wild plants at the last level, on top
	# of once (`seeds`: herbalism 1.0 doubles them; SkillSet.seed_luck).
	"seeds": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
	# The miner's sense (digging, backlog 2л.4; SkillSet.ore_sense, OreSense): from level
	# `sense_from` (0 never) ore hidden behind the stone struck now and then glints through
	# it, up to `sense_reach` cells behind it at the last level (1 at the first), after a
	# strike with the chance `sense_chance` at the last level (half of it at the first).
	"sense_from": {"type": "int", "min": 0, "max": 20, "default": 0},
	"sense_reach": {"type": "int", "min": 1, "max": 4, "default": 1},
	"sense_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Reading trails (hunting; SkillSet.trail_reach, BeastWays): from level `trail_from` (0 never) the trails of
	# the wild beasts that leave a `track` show, `trail_first` cells back along the way each came at that level,
	# up to `trail_reach` at the last one (at most as long as BeastWay.MOST keeps).
	"trail_from": {"type": "int", "min": 0, "max": 20, "default": 0},
	"trail_first": {"type": "int", "min": 1, "max": 160, "default": 30},
	"trail_reach": {"type": "int", "min": 1, "max": 160, "default": 30},
	# Fading (decision 202, SkillSet.rest): after `fade_after` game days unused the skill
	# loses its `fade` share of points a game day, never below `fade_floor` of its best.
	"fade_after": {"type": "float", "min": 0.0, "default": 3.0},
	"fade": {"type": "float", "min": 0.0, "max": 0.5, "default": 0.01},
	"fade_floor": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
}
