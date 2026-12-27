extends "res://tests/unit/test_case.gd"
## How distances, weights, warmth, times and dates are written, in metres and in feet (Units, Measure).

const Units := preload("res://src/shared/content/units.gd")
const Measure := preload("res://src/client/common/measure.gd")
const DeviceForms := preload("res://src/client/common/device_forms.gd")


func run() -> void:
	var was := Lang.code
	Lang.use("ru")
	_test_metric()
	_test_imperial()
	_test_every_language()
	_test_times()
	_test_device()
	Units.imperial = false
	Lang.use(was if was != "" else "en")


func _test_metric() -> void:
	Units.imperial = false
	_check(Measure.distance(103.4) == "103 м", "a short way in metres")
	_check(Measure.distance(1236.0) == "1,24 км", "a long one in kilometres, two decimals and a comma")
	_check(Measure.distance(9999.0) == "10,0 км" and Measure.distance(12345.0) == "12,3 км", "one decimal from ten on")
	_check(Measure.distance(999.7) == "1,00 км", "never «1000 м»")
	_check(Measure.heat(17.6) == "18°" and Measure.warmer(-5.0) == "-5°", "degrees as they are")
	_check(Lang.f("[kg]", [2.5]) == "2.5 кг", "a weight as it is")
	_check(Measure.round_length(72.0) == [50.0, "50 м"] and Measure.round_length(2600.0) == [2000.0, "2 км"],
		"the map's scale is a round length")


func _test_imperial() -> void:
	Units.imperial = true
	_check(Measure.distance(100.0) == "328 фт", "a short way in feet")
	_check(Measure.distance(1609.344) == "1,00 ми", "a mile")
	_check(Lang.f("[kg]", [2.5]) == "5.5 фунт", "a weight in pounds: %s" % Lang.f("[kg]", [2.5]))
	_check(Lang.f("[m]", [10]) == "33 фт", "whole metres are whole feet")
	_check(Lang.f("[m_s]", ["4"]) == "13.1 фт/с", "a speed written out turns too: %s" % Lang.f("[m_s]", ["4"]))
	_check(Lang.t(Lang.line("[caught_fish_weighs]", ["Ёрш", 1.0])) == "Ёрш, 2.20 фунт", "the server's line turns at the reader")
	_check(Measure.heat(20.0) == "68°" and Measure.warmer(5.0) == "+9°", "degrees by Fahrenheit")
	_check(Lang.f("[fx_feel_does]", [18, 12, 26]).contains("64°"), "a phrase with degrees")
	_check(Measure.round_length(72.0)[1] == "200 фт" and Measure.round_length(2000.0)[1] == "1 ми", "the map's scale")
	Units.imperial = false


## In each language every phrase with a unit has its word where Units finds it, and as many values as it turns.
func _test_every_language() -> void:
	var bad: Array[String] = []
	for l: Array in Lang.LANGS:
		Lang.use(l[0])
		var words := Lang.phrases(l[0])
		var english := Lang.phrases("en")
		for key: String in Units.PHRASES:
			var how: Array = Units.PHRASES[key]
			var kind: Array = Units.KINDS[how[0]]
			var template := Lang.t(key)
			if template == key:
				bad.append("%s: no %s" % [l[0], key])
			elif kind[1] != "" and Units.other_word(template, kind, words, english) == template:
				bad.append("%s: %s" % [l[0], template])
	_check(bad.is_empty(), "every phrase with a unit turns: %s" % ", ".join(bad))
	Lang.use("ru")


func _test_times() -> void:
	Measure.half_day = false
	Measure.dates = 0
	_check(Measure.clock(9, 5) == "09:05" and Measure.clock_at(86400 + 3661) == "01:01", "twenty-four hours")
	_check(Measure.stamp("2026-12-06T14:05:33") == "06.12.2026, 14:05", "a save's stamp")
	_check(Measure.stamp("") == "" and Measure.stamp("soon") == "soon", "what is no stamp stays")
	Measure.half_day = true
	_check(Measure.clock(0, 7) == "12:07 AM" and Measure.clock(12, 0) == "12:00 PM" and Measure.clock(23, 59) == "11:59 PM",
		"twelve hours")
	var said := range(Measure.DATES.size()).map(func(i: int) -> String: return Measure.date_as(i, 31, 12, 2026))
	_check(said == ["31.12.2026", "31/12/2026", "12/31/2026", "2026-12-31"], "the forms of a date: %s" % [said])
	Measure.half_day = false


## What the device's region and its pattern of a date mean.
func _test_device() -> void:
	_check(DeviceForms.region_of("en_US") == "US" and DeviceForms.region_of("zh-Hans-CN.UTF-8") == "CN"
		and DeviceForms.region_of("ru") == "", "the region of a locale")
	_check(DeviceForms.of_region("US") == {"imperial": true, "half_day": true, "dates": 2}, "as in the States")
	_check(DeviceForms.of_region("RU") == {"imperial": false, "half_day": false, "dates": 0}
		and DeviceForms.of_region("") == DeviceForms.of_region("RU"), "as in Russia, and where no region is known")
	var said := ["dd.MM.yyyy", "dd/MM/yyyy", "M/d/y", "yyyy-MM-dd", "yyyy. MM. dd.", "?"].map(func(p: String) -> int:
		return DeviceForms.of_pattern(p, 7))
	_check(said == [0, 1, 2, 3, 3, 7], "the patterns of a date: %s" % [said])
	_check(DeviceForms.get_all().has("dates"), "the device is asked")
