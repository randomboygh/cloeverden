extends RefCounted
## The measures a player reads (the user's ask 2026-12-23): metres, kilograms and °C, or feet, pounds and °F, by the
## setting «Единицы измерения». The game counts in metres, kilograms and °C, and so do its phrases and the lines of the
## server: a phrase with a measure in it stands in PHRASES, and `Lang` puts its values and its unit's word into the
## reader's measures as it puts the phrase together (`put`), so the code that says a thing need not know which are on.
## How a distance, a time and a date are written: `src/client/common/measure.gd`.

const FEET := 3.28084
const MILES := 0.621371
const POUNDS := 2.204623

## The kinds of measure: how much of the other unit is in one, the key of the unit's word and of the other's.
const KINDS := {
	"m": [FEET, "[unit_m]", "[unit_ft]"],
	"m_s": [FEET, "[unit_m_s]", "[unit_ft_s]"],
	"kg": [POUNDS, "[unit_kg]", "[unit_lb]"],
	# Without a word: kilometres, which the client writes itself (Measure.distance), how warm it is, and by how many
	# degrees warmer.
	"km": [MILES, "", ""],
	"heat": [1.8, "", ""],
	"warmer": [1.8, "", ""],
}
## The phrases with a measure in them: its kind, then the places of its values.
const PHRASES := {
	"[m]": ["m", 0], "[m_of]": ["m", 0], "[start_farther]": ["m", 0],
	"[m_lower]": ["m", 0], "[m_higher]": ["m", 0], "[the_cross_is_m]": ["m", 0], "[shows_trails]": ["m", 0],
	"[start_land_is_kept]": ["m", 0], "[no_claims_in_the_peace_circle_go]": ["m", 0],
	"[size_m]": ["m", 0], "[only_deep_underground_s_m]": ["m", 0],
	"[m_s]": ["m_s", 0],
	"[kg]": ["kg", 0], "[kg_n2]": ["kg", 1], "[kg_n3]": ["kg", 0, 1], "[plus_kg_s]": ["kg", 0], "[size_kg]": ["kg", 0],
	"[overload_of_kg]": ["kg", 0, 1], "[caught_fish_weighs]": ["kg", 1], "[caught_trophy_fish]": ["kg", 1],
	"[trophy_weight_by]": ["kg", 1], "[trophy_weight]": ["kg", 1], "[book_your_record]": ["kg", 0],
	"[level_of_carries]": ["kg", 2], "[carries_more_kg]": ["kg", 0], "[bag_slots_of_taken_of]": ["kg", 4, 5],
	"[bag_of_slots_taken_of]": ["kg", 2, 3], "[fx_heavy_does]": ["kg", 0, 1],
	"[d_n2]": ["heat", 1], "[book_date_text]": ["heat", 4], "[fx_feel_does]": ["heat", 0, 1, 2], "[fx_air]": ["heat", 0],
	"[fx_warm_does]": ["warmer", 0], "[fx_ill_chill_does]": ["warmer", 0], "[fx_clothes_does]": ["warmer", 0],
	"[fx_fire_does]": ["warmer", 0], "[fx_roof_does]": ["warmer", 0], "[fx_wet_does]": ["warmer", 0],
}

## Feet, pounds and °F in place of metres, kilograms and °C (Settings.use_marks).
static var imperial := false


## Phrase `key`, its `template` and `values` in the language's words, put together in the measures in use. `words` and
## `fallback` are the language's table and English's (Lang.Table).
static func put(key: String, template: String, values: Array, words: Dictionary, fallback: Dictionary) -> String:
	if not imperial or not PHRASES.has(key):
		return template % values
	var how: Array = PHRASES[key]
	var kind: Array = KINDS[how[0]]
	var out := values.duplicate()
	for i in range(1, how.size()):
		if how[i] < out.size():
			out[how[i]] = _turned(out[how[i]], how[0])
	return other_word(template, kind, words, fallback) % out


## `v` (a number or one written out) of kind `kind` in the other measure, a whole number for a whole one.
static func _turned(v: Variant, kind: String) -> Variant:
	if v is String:
		var n := snappedf(turned(v.replace(",", ".").to_float(), kind), 0.1)
		return str(roundi(n)) if is_equal_approx(n, roundf(n)) else str(n)
	var n := turned(float(v), kind)
	return roundi(n) if v is int else n


## `n` of kind `kind` in the other measure.
static func turned(n: float, kind: String) -> float:
	return n * KINDS[kind][0] + (32.0 if kind == "heat" else 0.0)


## `template` with the word of its unit in place of the metric one; a phrase the language takes from English has
## English's words.
static func other_word(template: String, kind: Array, words: Dictionary, fallback: Dictionary) -> String:
	if kind[1] == "":
		return template
	for table: Dictionary in [words, fallback]:
		var from: String = table.get(kind[1], "")
		var at := _word_at(template, from)
		if at >= 0:
			return template.left(at) + table.get(kind[2], "") + template.substr(at + from.length())
	return template


## Where word `word` stands in `text` after a value and a space, -1 for nowhere.
static func _word_at(text: String, word: String) -> int:
	if word == "":
		return -1
	var at := text.find(" " + word)
	while at >= 0:
		var end := at + 1 + word.length()
		var next := text.substr(end, 1)
		if text.rfind("%", at) >= 0 and (next == "" or (next.to_lower() == next.to_upper() and next != "/")):
			return at + 1
		at = text.find(" " + word, end)
	return -1
