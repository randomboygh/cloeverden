extends RefCounted
## How a distance, a time and a date are written for the player, by the settings «Единицы измерения», «Формат времени»
## and «Формат даты» (Settings.use_marks). The phrases with a measure in them turn by themselves (Units).

const Lang := preload("res://src/shared/content/lang.gd")
const Units := preload("res://src/shared/content/units.gd")

## The languages whose decimal mark is a comma.
const COMMA := ["ru", "uk", "pl", "de", "fr", "es", "pt", "it", "tr"]
## The forms of a date, in the order of the setting: 31.12.2026, 31/12/2026, 12/31/2026, 2026-12-31 (`date`).
const DATES := ["%02d.%02d.%d", "%02d/%02d/%d", "%02d/%02d/%d", "%d-%02d-%02d"]
## Feet are written up to so many, then miles.
const FEET_MOST := 1000
## The round numbers of a scale.
const ROUND := [2.0, 5.0, 10.0, 20.0, 50.0, 100.0, 200.0, 500.0, 1000.0]

## Twelve hours with AM and PM in place of twenty-four.
static var half_day := false
## Which of DATES.
static var dates := 0


## `metres` on the ground: «103 м», «1,24 км», «12,3 км» (two decimals under ten of them, the user's pick 2026-12-21);
## «340 ft», «0.77 mi».
static func distance(metres: float) -> String:
	var n := metres / 1000.0
	if Units.imperial:
		var feet := roundi(metres * Units.FEET)
		if feet < FEET_MOST:
			return Lang.f("[feet_n]", [feet])
		n = Units.turned(n, "km")
	elif roundi(metres) < 1000:
		return Lang.f("[m]", [roundi(metres)])
	return _long(("%.2f" if n < 9.995 else "%.1f") % n)


## `text` kilometres or miles.
static func _long(text: String) -> String:
	return Lang.f("[miles]" if Units.imperial else "[km]", [text.replace(".", ",") if Lang.code in COMMA else text])


## The largest round length that takes `most` metres or less, the least of them when none does: [metres, its words]
## (the scale of the map).
static func round_length(most: float) -> Array:
	var unit := 1.0 / Units.FEET if Units.imperial else 1.0
	var long := 1.0 / Units.MILES * 1000.0 if Units.imperial else 1000.0
	var out := []
	for n: float in ROUND:
		if out.is_empty() or (n * unit <= most and n < FEET_MOST):
			out = [n * unit, Lang.f("[feet_n]" if Units.imperial else "[m]", [roundi(n)])]
	for n: float in [1.0] + ROUND:
		if n * long <= most:
			out = [n * long, _long(str(roundi(n)))]
	return out


## Hour `h` (0..23) and minute `m`: «14:05» or «2:05 PM».
static func clock(h: int, m: int) -> String:
	if not half_day:
		return "%02d:%02d" % [h, m]
	return "%d:%02d %s" % [posmod(h - 1, 12) + 1, m, "AM" if h < 12 else "PM"]


## Second `s` of any day.
static func clock_at(s: int) -> String:
	return clock(posmod(s, 86400) / 3600, posmod(s, 3600) / 60)


static func date(d: int, m: int, y: int) -> String:
	return date_as(dates, d, m, y)


## The date in form `which` of DATES.
static func date_as(which: int, d: int, m: int, y: int) -> String:
	return DATES[which] % ([m, d, y] if which == 2 else [y, m, d] if which == 3 else [d, m, y])


## The day and the time of `iso` ("2026-12-26T14:05:33", as saves keep it); `iso` itself when it is no such thing.
static func stamp(iso: String) -> String:
	var parts := iso.replace("T", " ").split(" ")
	var day := parts[0].split("-")
	if parts.size() < 2 or day.size() != 3 or not parts[1].contains(":"):
		return iso
	var at := parts[1].split(":")
	return "%s, %s" % [date(int(day[2]), int(day[1]), int(day[0])), clock(int(at[0]), int(at[1]))]


## How warm `c` °C is, «18°».
static func heat(c: float) -> String:
	return "%d°" % roundi(Units.turned(c, "heat") if Units.imperial else c)


## `c` degrees more or less, «+5°».
static func warmer(c: float) -> String:
	return "%+d°" % roundi(Units.turned(c, "warmer") if Units.imperial else c)
