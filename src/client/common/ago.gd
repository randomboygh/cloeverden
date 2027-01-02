extends RefCounted
## How long ago something was and how long it took, in words («3 дня назад», «52 ч»), as every window says it. All static.

const Lang := preload("res://src/shared/content/lang.gd")


## How long before `now` a world saved at `saved` was, in words ("[ago_today]", "[ago_hours]" ...);
## both are "YYYY-MM-DDTHH:MM:SS" in local time. "" when `saved` is not a time (a world not made yet).
static func text(saved: String, now: String) -> String:
	if saved == "" or now == "":
		return ""
	return unix(Time.get_unix_time_from_datetime_string(saved), Time.get_unix_time_from_datetime_string(now))


## How long before `at` time `then` was (both whole seconds), in words as `text` says it.
static func unix(then: int, at: int) -> String:
	if then <= 0 or at < then:
		return ""
	var minutes := int((at - then) / 60.0)
	if minutes < 1:
		return Lang.t("[ago_now]")
	if minutes < 60:
		return Lang.f("[ago_minutes]", [minutes])
	var days := int(floor(at / 86400.0) - floor(then / 86400.0))
	if days == 0:
		return Lang.f("[ago_hours]", [minutes / 60]) if minutes < 360 else Lang.t("[ago_today]")
	if days == 1:
		return Lang.t("[ago_yesterday]")
	if days < 7:
		return Lang.f("[ago_days]", [days])
	if days < 14:
		return Lang.t("[ago_last_week]")
	if days < 30:
		return Lang.f("[ago_weeks]", [days / 7])
	if days < 60:
		return Lang.t("[ago_last_month]")
	if days < 365:
		return Lang.f("[ago_months]", [days / 30])
	return Lang.t("[ago_long]")


## `seconds` as the game says a while of play: whole hours from one on («52 ч»), minutes under it.
static func span(seconds: float) -> String:
	return Lang.f("[h]", [int(seconds / 3600.0)]) if seconds >= 3600.0 else Lang.f("[min]", [int(seconds / 60.0)])


## The time now as the worlds' files say it (Time.get_datetime_string_from_system, the device's own), in seconds.
static func now() -> int:
	return int(Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system()))


## Unix seconds `at` in the same count.
static func local(at: int) -> int:
	return at + int(Time.get_time_zone_from_system().bias) * 60
