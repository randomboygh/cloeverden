extends RefCounted
## The benchmark's short check «Scale» (the user's ask 2026-12-29: zoomed out, the game slows down): what the smallest pixel
## («Масштаб», the most of the world on the screen) costs a frame against the normal one, in the forest by day, on a walk
## through new land and at the camp at night, and which parts of the picture the night at that scale goes on: there alone a
## phone's browser lost frames by it (the first run, 2026-12-29: 59 to 45 a second, nearly all of it the graphics chip's; the
## forest by day and the walk stayed at the screen's rate).
## A check for one question (BenchPlans.SHORT): run with the waits and the turns of the quick check (BenchQuick), it leaves
## the list once its question is settled.

const Quick := preload("res://src/client/ui/bench/bench_quick.gd")

const KIND := "scale"
## The parts hidden by turns at the smallest pixel, by the camp at night: RenderToggles' names, how the report calls them.
const PARTS := [[["light: fires and torches"], "small lights"], [["light: sun and moon shadow"], "the moon's shadow"],
	[["chunks: trees", "chunks: tree shadows"], "trees"], [["chunks: grass", "chunks: bushes"], "grass and bushes"],
	[Quick.WATER, "water"]]


## Its cases: the forest's (`here`) after the base there, the walk to the camp, the camp's night with `light` in hand and what
## it goes on. `s`: the settings. Without `cheats` no night. `kept`: the settings a whole case is timed with, its part hidden
## by turns or not.
static func cases(here: String, s, cheats: bool, light: String) -> Array:
	var now: int = s.values.pixel_scale
	if now == 0:
		return []
	var out := _smaller(s, now, "graphics", "", here, {"ref": "first"})
	var least := _size(s, 0)
	out.append(_case("world", "walk %d s to the camp, pixel ×%s by turns" % [Quick.WALK_MS / 1000, least], here,
		{"walk": true, "to": Quick.CAMP, "ms": Quick.WALK_MS, "scene": "the walk, pixel ×%s" % least,
		"values": {"pixel_scale": 0}, "part": "with a pixel ×%s" % least}))
	if not cheats:
		return out
	var night := {"hour": 0.0, "hold": light}
	out.append(_case("camp", "night, torch in hand, normal pixel", Quick.CAMP,
		{"anchor": true, "ref": "first", "settle": Quick.NIGHT_SETTLE_MS, "scene": "the camp at night with a torch"}.merged(night)))
	out.append_array(_smaller(s, now, "camp", "night, ", Quick.CAMP, night))
	night.kept = {"pixel_scale": 0}
	out.append(_case("camp", "night, pixel ×%s" % least, Quick.CAMP,
		{"anchor": true, "ref": "first", "scene": "the camp at night, pixel ×%s" % least}.merged(night)))
	for p: Array in PARTS:
		out.append(_case("camp", "night, pixel ×%s, %s hidden" % [least, p[1]], Quick.CAMP,
			{"hide": p[0], "part": "without " + p[1]}.merged(night)))
	if s.values.shadow_quality >= Quick.MANY_SHADOWS_FROM:
		out.append(_case("camp", "night, pixel ×%s, the nearest light's real shadow alone" % least, Quick.CAMP,
			{"one_shadow": true, "part": "with the nearest light's real shadow alone"}.merged(night)))
	return out


## Every pixel smaller than the normal one (`now`) against it by turns, at `place`, with `more` set.
static func _smaller(s, now: int, group: String, name: String, place: String, more: Dictionary) -> Array:
	return range(now).map(func(i: int) -> Dictionary: return _case(group, "%spixel ×%s against the normal one" % [name, _size(s, i)],
		place, {"values": {"pixel_scale": i}, "part": "with a pixel ×%s" % _size(s, i)}.merged(more)))


static func _case(group: String, name: String, place: String, more: Dictionary) -> Dictionary:
	return {"of": KIND, "group": group, "name": name, "place": place}.merged(more)


static func _size(s, i: int) -> String:
	return str(s.PIXEL_SIZES[i])
