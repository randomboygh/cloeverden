extends RefCounted
## How the device writes measures, times and dates (the user's pick 2026-12-27: the settings begin as the system has them):
## on Android and in a browser asked of the system itself, on a computer known by the region of its language. Read once.

const Journal := preload("res://src/shared/log/journal.gd")

## The regions with feet, pounds and °F, with a clock of twelve hours, with the year first, with dots in a date.
const IMPERIAL := ["US", "LR", "MM"]
const HALF_DAY := ["US", "CA", "AU", "NZ", "IN", "PK", "BD", "PH", "MY", "EG", "SA", "AE", "JO", "CO", "KR", "DO", "SV", "HN",
	"NI", "PA", "PR"]
const YEAR_FIRST := ["CN", "JP", "KR", "TW", "HU", "LT", "SE", "CA", "IR", "MN", "ZA"]
const SLASHES := ["GB", "IE", "FR", "ES", "IT", "PT", "BR", "MX", "AR", "CO", "CL", "PE", "VE", "AU", "NZ", "IN", "GR", "BE",
	"EG", "SA", "AE", "MY", "TH", "VN", "ID", "PH", "PK", "BD", "HK", "SG"]
const PAGE := """(function () { 'use strict';
	try {
		var l = navigator.language || 'en';
		var region = '';
		try { region = new Intl.Locale(l).maximize().region || ''; } catch (e) {}
		var h = new Intl.DateTimeFormat(undefined, {hour: 'numeric'}).resolvedOptions().hour12;
		var d = new Intl.DateTimeFormat(undefined, {year: 'numeric', month: '2-digit', day: '2-digit'})
			.formatToParts(new Date()).map(function (p) {
				return {year: 'yyyy', month: 'MM', day: 'dd'}[p.type] || p.value; }).join('');
		return JSON.stringify([region, !!h, d]);
	} catch (e) { return ''; }
})()"""

## What the device said: {imperial, half_day, dates}; {} before it is asked.
static var _known := {}


## {imperial: feet and pounds, half_day: twelve hours, dates: the index of Measure.DATES}.
static func get_all() -> Dictionary:
	if _known.is_empty():
		_known = _ask()
	return _known


static func _ask() -> Dictionary:
	var out := of_region(region_of(OS.get_locale()))
	if OS.has_feature("web"):
		var said: Variant = JSON.parse_string(str(JavaScriptBridge.eval(PAGE, true)))
		if said is Array and said.size() == 3:
			out = of_region(str(said[0]))
			out.half_day = said[1] == true
			out.dates = of_pattern(str(said[2]), out.dates)
	elif OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"):
		_ask_android(out)
	Journal.info("start", "the device's forms: imperial %s, twelve hours %s, date %d" % [out.imperial, out.half_day, out.dates])
	return out


## The phone's own switches of the clock and the date.
static func _ask_android(out: Dictionary) -> void:
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var format = JavaClassWrapper.wrap("android.text.format.DateFormat")
	var locales = JavaClassWrapper.wrap("java.util.Locale")
	if activity == null or format == null or locales == null:
		return
	var half = format.is24HourFormat(activity)
	if JavaClassWrapper.get_exception() == null and half is bool:
		out.half_day = not half
	var pattern = format.getBestDateTimePattern(locales.getDefault(), "yyyyMMdd")
	if JavaClassWrapper.get_exception() == null and pattern is String:
		out.dates = of_pattern(pattern, out.dates)


## The region of locale `locale` ("en_US", "zh_Hans_CN.UTF-8"), "" where it names none.
static func region_of(locale: String) -> String:
	for part in locale.replace("-", "_").get_slice(".", 0).get_slice("@", 0).split("_").slice(1):
		if part.length() == 2:
			return part.to_upper()
	return ""


static func of_region(region: String) -> Dictionary:
	var dates := 2 if region == "US" else 3 if region in YEAR_FIRST else 1 if region in SLASHES else 0
	return {"imperial": region in IMPERIAL, "half_day": region in HALF_DAY, "dates": dates}


## The form nearest to `pattern` ("dd.MM.yyyy", "M/d/y"), `other` for one without a day, a month and a year.
static func of_pattern(pattern: String, other: int) -> int:
	var y := pattern.findn("y")
	var m := pattern.find("M")
	var d := pattern.find("d")
	if y < 0 or m < 0 or d < 0:
		return other
	if y < d and y < m:
		return 3
	if m < d:
		return 2
	return 0 if pattern.contains(".") else 1
