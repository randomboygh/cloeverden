extends RefCounted
## The skills (Skills, decision 164): what kind of work each grows from and speeds up
## (`role`, the engine asks by it), its place in the window (`order`), its levels and the
## points of work the first one takes, each next `growth` times more, how much faster
## the work is at the last level (`speed`: the share of pace added, 1 = twice as fast),
## the points a whole thing gives where the work has no time of its own
## (`each`: a beast killed, a fish caught), the chance at the last level of one more of
## what the work gives (`yield`), the quality it adds at the last level to what the
## work gets or to the most a thing made can be (`quality`, points of 1..100, Quality), how much less stamina the work costs at the last
## level (`effort`, a share of the cost), how much more a blow of the work does
## (`might`, a share of the tool's power: hunting), by what share the wary beasts notice
## one stalking nearer at the last level (`stealth`: hunting, Wildlife.notice) and the chance a swing does not
## wear the tool (`care`), and the most health it adds at the last level (`health`, given
## a whole cell of Vitals.CELL at a time as the levels go: physique, role `endure`, grows
## from the health lost and the time spent hungry, thirsty, cold or hot; its `each` is the
## points for one health lost), and the kilograms it adds to the carrying limit at the
## last level (`carry`, an even share at each level: strength, role `carry`, grows from
## walking with a heavy load). docs/balance/GAME_BALANCE_DESIGN.md has the formulas.
## Articles of the knowledge book on how the world works (decision 200, stage 3): `title`, the
## text in `description` (2–4 lines), the place in the list (`order`), the event of the
## character's life that opens it (Knowledge.EVENTS: "start" open from the first day), the
## picture: an interface icon by name (`icon`, UiStyle, or a picture of the body's state,
## ItemIcons.UI: heart, food, water…) or a thing's (`item`), and the strip of the «Мир» tab it
## stands under (`section`: the body's state, the skills or the world; `tips`: a topic of the
## «Советы» tab). `tips` are short tips, one sentence or two each (`description`), with a picture
## of their own: the loading screen shows them in turn, the book under their article. A tip whose
## thing is not loaded (its bundle is off) is left out.
const FIELDS := {
	"order": {"type": "int", "min": 0, "default": 0},
	"section": {"type": "enum", "values": ["world", "body", "skills", "tips", "start"], "default": "world"},
	"opens": {"type": "enum", "values": ["start", "night", "hungry", "thirsty", "cold", "wet", "rain", "snow",
		"hurt", "tired", "death", "campfire", "station", "autumn", "winter", "fossil", "storm", "thin_ice", "path", "wildfire", "skill",
		"weather_signs", "ill", "crew", "spoiled", "insect", "fish", "crossing", "afloat", "climb", "phenomenon", "dawn", "whale"]},
	# When the article is needed: the first time this event comes in a character's life (Knowledge.EVENTS; "" never),
	# a quiet line on the screen (BookHint, decision 242) names what has come over them (`hint`) and what to do about
	# it at once (`advice`, both keys), and a tap on it opens the article. Its picture is the article's `icon`.
	"hint_at": {"type": "enum", "values": ["", "night", "hungry", "thirsty", "cold", "wet", "rain", "snow", "hurt",
		"tired", "death", "campfire", "station", "autumn", "winter", "fossil", "storm", "thin_ice", "path", "wildfire",
		"skill", "weather_signs", "ill", "crew", "spoiled", "insect", "fish", "crossing", "afloat", "climb", "dawn", "whale"],
		"default": ""},
	"hint": {"type": "string", "default": ""},
	"advice": {"type": "string", "default": ""},
	# The states of the character it explains (the client's BodyState.KEYS): the hint of one leads to it (PersonHints).
	"states": {"type": "list", "of": "enum", "values": ["gold", "mend", "warm", "vigor", "rested", "table", "calm", "masked",
		"visions", "spores", "drunk", "ill", "cold", "chilled", "sleep", "food", "water", "breath", "load", "feel", "swimming",
		"clothes", "fire", "fireside", "bath", "roof", "wet", "toil"], "default": []},
	# An article that `opens` by a phenomenon: at the first meeting with one of these.
	"phenomena": {"type": "list", "of": "ref:phenomena", "soft": true, "default": [], "rel": "opened_by"},
	"icon": {"type": "string", "default": ""},
	"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"},
	"tips": {"type": "entries", "default": [], "fields": {
		"description": {"type": "string"},
		"icon": {"type": "string", "default": ""},
		"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"}}},
	# A newcomer's milestones, in order (the article «Первый день», decision 242; FirstDay): `title`, what to
	# do, and `description`, where to get what it takes (keys); the thing it is about (`item`), or an interface
	# `icon` for its picture; what tells it is done (`done`): the thing was in the bag (a tool: any of its
	# class), the character's own bed stands, their land or their team's is claimed, a night was lived
	# through; and when it is told (`when`): always, on a server only, or first of all from the dusk on.
	# `line`: the words of the line on the screen for a milestone that nothing is made for.
	"steps": {"type": "entries", "default": [], "fields": {
		"title": {"type": "string"},
		"description": {"type": "string"},
		"line": {"type": "string", "default": ""},
		"icon": {"type": "string", "default": ""},
		"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"},
		"done": {"type": "enum", "values": ["had", "bed", "land", "dawn"], "default": "had"},
		"when": {"type": "enum", "values": ["always", "server", "dusk"], "default": "always"},
	}},
	# Where the raw things of the milestones come from, in a few words (`title`, a key) for the line on the screen.
	"finds": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "soft": true, "rel": "pictures"},
		"title": {"type": "string"},
	}},
}
